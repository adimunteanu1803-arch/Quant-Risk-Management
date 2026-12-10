
clear;
clc;
close all;

%% 1. Importazione dei dati storici

file = 'DATI_STORICI.xlsx';

fogli = sheetnames(file);
n = 5;
alpha = 0.05;

P = [];

for i = 1:n

    dati = readtable(file, 'Sheet', fogli(i));

    % Estrazione dei prezzi di chiusura
    prezzi = dati.Ultimo;

    % Ordinamento cronologico crescente
    P(:,i) = flipud(prezzi);

end

%% 2. Calcolo dei log-rendimenti dei cinque titoli

R = diff(log(P));

%% 3. Costruzione del portafoglio equipesato

% Pesi del portafoglio (20% per ogni titolo)
w = ones(n,1)/n;

% Conversione dei log-rendimenti in rendimenti semplici
R_semplici = exp(R) - 1;

% Rendimento semplice del portafoglio
R_port_semplice = R_semplici * w;

% Log-rendimento del portafoglio
R_port = log(1 + R_port_semplice);

% Matrice dei rendimenti dei titoli e del portafoglio
R_tot = [R, R_port];


%% 4. Calcolo del VaR e CVaR al 5% secondo formula in classe

VaR = zeros(n+1,1);
CVaR = zeros(n+1,1);

for i = 1:n+1

    % Ordinamento crescente dei log-rendimenti
    X = sort(R_tot(:,i));

    % Numero di osservazioni
    N = length(X);

    % Indice del quantile superiore
    k = floor(N * alpha) + 1;

    % Quantile superiore
    q = X(k);

    % VaR 
    VaR(i) = -q;

    % CVaR 
    CVaR(i) = mean(max(q - X, 0))/alpha - q;

end

%% 5. Visualizzazione dei risultati in MATLAB

Titoli = ["RACE"; "ISP"; "LDOF"; "ENEI"; "AAPLE";
          "Portafoglio equipesato"];

Risultati = table(Titoli, VaR, CVaR, ...
    VaR*100, CVaR*100, ...
    'VariableNames', {'Titolo', 'VaR_5', 'CVaR_5', ...
    'VaR_percentuale', 'CVaR_percentuale'});

disp(Risultati);


%% 6. Optimal Capital Allocation - Dhaene et al. (2012)

% Parametri del modello
p = 1 - alpha;
v = ones(n,1)/n;

% Perdita complessiva del portafoglio
S = -R_port;

% Costruzione dei contributi individuali alle perdite
% coerenti con il log-rendimento del portafoglio

fattore = ones(size(R_port_semplice));
ind = R_port_semplice ~= 0;

fattore(ind) = R_port(ind)./R_port_semplice(ind);

X = -(R_semplici .* w') .* fattore;

%% 7. Calcolo di h(S) tramite funzione del paper

% Quantile empirico delle perdite al 95%
S_ordinato = sort(S);
N = length(S);

q_S = S_ordinato(ceil(N*p));

% Funzione indicatrice degli scenari di perdita
I = double(S > q_S);

% Funzione di ponderazione h(S)
h = I/mean(I);

%% 8. Calcolo dei valori attesi 

% Valori attesi ponderati delle perdite individuali
EXh = mean(X .* h, 1)';

% Valore atteso ponderato della perdita del portafoglio
ESh = mean(S .* h);

%% 9. Capitale complessivo da allocare

K_VaR = VaR(end);
K_CVaR = CVaR(end);

%% 10. Optimal Capital Allocation

% Allocazione con K = VaR
Allocazione_VaR = EXh + v*(K_VaR - ESh);

% Allocazione con K = CVaR
Allocazione_CVaR = EXh + v*(K_CVaR - ESh);

%% 11. Tabella dei risultati

Titoli_CA = ["RACE"; "ISP"; "LDOF"; "ENEI"; "AAPLE";
             "Totale portafoglio"];

Risultati_CA = table(Titoli_CA, ...
    [v; sum(v)]*100, ...
    [Allocazione_VaR; sum(Allocazione_VaR)]*100, ...
    [Allocazione_CVaR; sum(Allocazione_CVaR)]*100, ...
    'VariableNames', {'Titolo', ...
                      'Peso_percentuale', ...
                      'Allocazione_VaR_percentuale', ...
                      'Allocazione_CVaR_percentuale'});

%% 12. Visualizzazione dei risultati in MATLAB

disp(' ');
disp('OPTIMAL CAPITAL ALLOCATION - DHAENE ET AL. (2012)');
disp(Risultati_CA);