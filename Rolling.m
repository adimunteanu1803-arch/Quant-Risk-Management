%% Rolling Capital Allocation (finestra di 800 dati)
% Calcolo dell'andamento nel tempo della Optimal Capital Allocation (Dhaene et al., 2012)
% con distanza D quadratica e finestra rolling di 800 osservazioni

clear;
clc;
close all;

%% 1. Importazione dei dati storici
file = 'DATI_STORICI.xlsx';

% Controllo sul nome del file Excel
if exist(file, 'file') ~= 2 && exist('DATI_STORICI_2.xlsx', 'file') == 2
    file = 'DATI_STORICI_2.xlsx';
end

fogli = sheetnames(file);
n = 5;              % Numero di titoli
alpha = 0.05;       % Livello di confidenza (5%)
p = 1 - alpha;      % Livello di confidenza nel paper (95%)
W = 800;            % Ampiezza della finestra rolling

P = [];             % Matrice dei prezzi di chiusura

for i = 1:n
    % Lettura del foglio i-esimo
    dati = readtable(file, 'Sheet', fogli(i), 'VariableNamingRule', 'preserve');
    
    % Estrazione dei prezzi di chiusura
    prezzi = dati.Ultimo;
    
    % Ordinamento cronologico crescente
    P(:, i) = flipud(prezzi);
    
    % Estrazione e conversione delle date dal primo foglio
    if i == 1
        date_str = flipud(dati.Data);
        if iscell(date_str) || ischar(date_str) || isstring(date_str)
            date_prezzi = datetime(date_str, 'InputFormat', 'dd.MM.yyyy');
        else
            date_prezzi = date_str;
        end
    end
end

%% 2. Calcolo dei log-rendimenti e impostazione finestra rolling
% Log-rendimenti giornalieri dei cinque titoli
R = diff(log(P));

% Allineamento delle date ai log-rendimenti
date_rendimenti = date_prezzi(2:end);

% Numero totale di osservazioni dei log-rendimenti
N_tot = size(R, 1);

% Numero totale di finestre rolling da 800 dati
num_finestre = N_tot - W + 1;

% Date corrispondenti alla fine di ogni finestra rolling
date_rolling = date_rendimenti(W:end);

%% 3. Parametri del modello e inizializzazione matrici
% Pesi del portafoglio equipesato (20% per ogni titolo)
w = ones(n, 1) / n;

% Pesi v nella funzione distanza D
v = ones(n, 1) / n;

% Matrici per salvare i risultati della capital allocation nel tempo
Rolling_Alloc_VaR  = zeros(num_finestre, n);
Rolling_Alloc_CVaR = zeros(num_finestre, n);

% Vettori per salvare VaR e CVaR del portafoglio in ogni finestra
Rolling_K_VaR  = zeros(num_finestre, 1);
Rolling_K_CVaR = zeros(num_finestre, 1);

%% 4. Ciclo Rolling Window (scorrimento di 1 giorno alla volta)
for t = 1:num_finestre
    
    % Selezione della finestra di 800 dati
    R_win = R(t : t + W - 1, :);
    
    % Conversione dei log-rendimenti in rendimenti semplici
    R_semplici = exp(R_win) - 1;
    
    % Rendimento semplice del portafoglio equipesato
    R_port_semplice = R_semplici * w;
    
    % Log-rendimento del portafoglio equipesato
    R_port = log(1 + R_port_semplice);
    
    % Ordinamento crescente dei log-rendimenti del portafoglio
    R_port_ord = sort(R_port);
    
    % Indice e valore del quantile superiore al 5% secondo formula in classe
    k = floor(W * alpha) + 1;
    q = R_port_ord(k);
    
    % Capitale complessivo K nella finestra (VaR e CVaR al 5%)
    K_VaR  = -q;
    K_CVaR = mean(max(q - R_port_ord, 0)) / alpha - q;
    
    % Perdita complessiva del portafoglio
    S = -R_port;
    
    % Costruzione dei contributi individuali alle perdite
    % coerenti con il log-rendimento del portafoglio
    fattore = ones(size(R_port_semplice));
    ind = R_port_semplice ~= 0;
    fattore(ind) = R_port(ind) ./ R_port_semplice(ind);
    
    X = -(R_semplici .* w') .* fattore;
    
    % Quantile empirico delle perdite al 95%
    S_ordinato = sort(S);
    q_S = S_ordinato(ceil(W * p));
    
    % Funzione indicatrice degli scenari di perdita
    I = double(S > q_S);
    
    % Funzione di ponderazione h(S) tramite formula del paper
    h = I / mean(I);
    
    % Valori attesi ponderati delle perdite individuali e del portafoglio
    EXh = mean(X .* h, 1);
    ESh = mean(S .* h);
    
    % Optimal Capital Allocation con distanza D quadratica (Dhaene et al., 2012)
    Allocazione_VaR  = EXh + v' * (K_VaR  - ESh);
    Allocazione_CVaR = EXh + v' * (K_CVaR - ESh);
    
    % Salvataggio dei risultati della finestra t
    Rolling_Alloc_VaR(t, :)  = Allocazione_VaR;
    Rolling_Alloc_CVaR(t, :) = Allocazione_CVaR;
    Rolling_K_VaR(t)         = K_VaR;
    Rolling_K_CVaR(t)        = K_CVaR;
end

%% 5. Controllo che la somma delle allocazioni sia uguale a K
errore_max_VaR  = max(abs(sum(Rolling_Alloc_VaR, 2)  - Rolling_K_VaR));
errore_max_CVaR = max(abs(sum(Rolling_Alloc_CVaR, 2) - Rolling_K_CVaR));
fprintf('Numero di finestre rolling calcolate: %d (dal %s al %s)\n', ...
    num_finestre, datestr(date_rolling(1)), datestr(date_rolling(end)));
fprintf('Errore massimo di quadratura (sum K_i - K): VaR = %.2e | CVaR = %.2e\n\n', ...
    errore_max_VaR, errore_max_CVaR);

%% 6. Grafici dell'andamento della Capital Allocation nel tempo
nomi_legenda = {'Ferrari (RACE)', 'Intesa Sanpaolo (ISP)', ...
                'Leonardo (LDOF)', 'Enel (ENEI)', 'Apple (AAPLE)'};

% Grafico Rolling Capital Allocation con K = VaR al 5%
figure('Name', 'Rolling Capital Allocation - VaR 5%', 'NumberTitle', 'off');
plot(date_rolling, Rolling_Alloc_VaR * 100, 'LineWidth', 1.6);
hold on;
% Capitale totale K_VaR del portafoglio
plot(date_rolling, Rolling_K_VaR * 100, '--k', 'LineWidth', 1.5);
hold off;
title('Andamento Rolling Capital Allocation con K = VaR_{5%} (Finestra = 800 giorni)');
xlabel('Data (fine finestra rolling)');
ylabel('Capitale Allocato K_i (%)');
legend([nomi_legenda, {'Totale Portafoglio K_{VaR}'}], 'Location', 'best');
grid on;

% Grafico Rolling Capital Allocation con K = CVaR al 5%
figure('Name', 'Rolling Capital Allocation - CVaR 5%', 'NumberTitle', 'off');
plot(date_rolling, Rolling_Alloc_CVaR * 100, 'LineWidth', 1.6);
hold on;
% Capitale totale K_CVaR del portafoglio
plot(date_rolling, Rolling_K_CVaR * 100, '--k', 'LineWidth', 1.5);
hold off;
title('Andamento Rolling Capital Allocation con K = CVaR_{5%} (Finestra = 800 giorni)');
xlabel('Data (fine finestra rolling)');
ylabel('Capitale Allocato K_i (%)');
legend([nomi_legenda, {'Totale Portafoglio K_{CVaR}'}], 'Location', 'best');
grid on;

% Grafico delle quote percentuali relative K_i(t) / K(t)
figure('Name', 'Quote Percentuali Rolling Capital Allocation', 'NumberTitle', 'off');

subplot(2, 1, 1);
quote_VaR = (Rolling_Alloc_VaR ./ Rolling_K_VaR) * 100;
plot(date_rolling, quote_VaR, 'LineWidth', 1.5);
title('Quota Relativa di Capitale Allocato K_i(t) / K_{VaR}(t) (%)');
ylabel('Quota (%)');
legend(nomi_legenda, 'Location', 'eastoutside');
grid on;

subplot(2, 1, 2);
quote_CVaR = (Rolling_Alloc_CVaR ./ Rolling_K_CVaR) * 100;
plot(date_rolling, quote_CVaR, 'LineWidth', 1.5);
title('Quota Relativa di Capitale Allocato K_i(t) / K_{CVaR}(t) (%)');
xlabel('Data (fine finestra rolling)');
ylabel('Quota (%)');
legend(nomi_legenda, 'Location', 'eastoutside');
grid on;

%% 7. Tabella riassuntiva dei risultati rolling
Tabella_Rolling = table(nomi_legenda', ...
    Rolling_Alloc_VaR(1, :)' * 100, ...
    Rolling_Alloc_VaR(end, :)' * 100, ...
    mean(Rolling_Alloc_VaR, 1)' * 100, ...
    Rolling_Alloc_CVaR(1, :)' * 100, ...
    Rolling_Alloc_CVaR(end, :)' * 100, ...
    mean(Rolling_Alloc_CVaR, 1)' * 100, ...
    'VariableNames', {'Titolo', ...
                      'VaR_Inizio_pct', 'VaR_Fine_pct', 'VaR_Media_pct', ...
                      'CVaR_Inizio_pct', 'CVaR_Fine_pct', 'CVaR_Media_pct'});

disp('=== RIEPILOGO ROLLING CAPITAL ALLOCATION (VALORI IN %) ===');
disp(Tabella_Rolling);