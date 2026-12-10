%% Esercizio - Punto 2: Analisi Log-Rendimenti (15 grafici totali, 3 per titolo)
% Per questo programma è stata usata la libreria Statistics and Machine
% Learning Toolbox (obbligatoria per il running del programma)
clear; clc; close all;

% Ricerca automatica del file Excel
nome_file = 'DATI_STORICI.xlsx';

if exist(nome_file, 'file') ~= 2
    % Cerca nella stessa cartella in cui è salvato lo script Codice5_titoli.m
    cartella_script = fileparts(mfilename('fullpath'));
    percorso_script = fullfile(cartella_script, nome_file);
    
    if exist(percorso_script, 'file') == 2
        nome_file = percorso_script;
    else
        % Apre una finestra per selezionare il file manualmente sul PC
        [file_scelto, percorso_scelto] = uigetfile({'*.xlsx;*.xls', 'File Excel (*.xlsx, *.xls)'}, ...
            'Seleziona il file DATI_STORICI.xlsx');
        if isequal(file_scelto, 0)
            error('Nessun file selezionato. Esecuzione interrotta.');
        end
        nome_file = fullfile(percorso_scelto, file_scelto);
    end
end

% Nomi esatti dei 5 fogli
fogli = {'RACE Dati Storici', 'ISP Dati Storici', 'LDOF Dati Storici', ...
         'ENEI Dati Storici', 'AAPLE Dati Storici'};
nomi_titoli = {'Ferrari (RACE)', 'Intesa Sanpaolo (ISP)', 'Leonardo (LDOF)', ...
               'Enel (ENEI)', 'Apple (AAPL)'};

num_titoli = length(fogli);

for i = 1:num_titoli
    % Lettura del foglio Excel con i dati del titolo i-esimo
    T = readtable(nome_file, 'Sheet', fogli{i}, 'VariableNamingRule', 'preserve');
    
    % Rimuove le righe dove Data o Ultimo sono vuoti/NaN
    T = rmmissing(T, 'DataVariables', {'Data', 'Ultimo'});
    
    % Verifica e conversione della colonna delle date in formato datetime
    if iscell(T.Data) || ischar(T.Data) || isstring(T.Data)
        T.Data = datetime(T.Data, 'InputFormat', 'dd.MM.yyyy');
    end
    
    % Ordinamento cronologico crescente (dal più vecchio al più recente)
    T = sortrows(T, 'Data', 'ascend');
    
    % Estrazione dei prezzi di chiusura (colonna 'Ultimo') e delle relative date
    prezzi = T.Ultimo;
    date_prezzi = T.Data;
    
    % Calcolo dei log-rendimenti giornalieri: r_t = ln(P_t) - ln(P_{t-1})
    log_rendimenti = diff(log(prezzi));
    
    % Allineamento temporale
    date_rendimenti = date_prezzi(2:end);
    
    % Salvataggio nella matrice dei rendimenti (1014 x 5) per i punti successivi
    if i == 1
        R_portafoglio = zeros(length(log_rendimenti), num_titoli);
    end
    R_portafoglio(:, i) = log_rendimenti;
    
    % 1. Andamento del log-rendimento
    figure('Name', ['Andamento Log-Rendimenti - ', nomi_titoli{i}]);
    plot(date_rendimenti, log_rendimenti, 'b');
    title(['Andamento Giornaliero dei Log-Rendimenti (', nomi_titoli{i}, ')']);
    xlabel('Data');
    ylabel('Log-Rendimento');
    grid on;
    
    % 2. Indici di statistica descrittiva
    media_log   = mean(log_rendimenti);
    dev_std_log = std(log_rendimenti);
    asimmetria  = skewness(log_rendimenti);
    curtosi     = kurtosis(log_rendimenti); % (per una Normale è 3)
    
    % Stampa dei risultati nella Command Window
    fprintf('--- Statistica Descrittiva: %s ---\n', nomi_titoli{i});
    fprintf('Media: %.6f\n', media_log);
    fprintf('Deviazione Standard: %.6f\n', dev_std_log);
    fprintf('Asimmetria (Skewness): %.4f\n', asimmetria);
    fprintf('Curtosi (Kurtosis): %.4f\n\n', curtosi);
    
    % 3. Istogramma con sovrapposizione della normale teorica
    figure('Name', ['Istogramma e Distribuzione - ', nomi_titoli{i}]);
    histogram(log_rendimenti, 50, 'Normalization', 'pdf', 'FaceColor', '#0072BD');
    hold on;
    x_val = linspace(min(log_rendimenti), max(log_rendimenti), 100);
    y_val = normpdf(x_val, media_log, dev_std_log);
    plot(x_val, y_val, 'r', 'LineWidth', 2);
    title(['Istogramma dei Log-Rendimenti vs Normale (', nomi_titoli{i}, ')']);
    xlabel('Log-Rendimento');
    ylabel('Densità di Probabilità');
    legend(['Dati Empirici ', nomi_titoli{i}], 'Distribuzione Normale Teorica');
    grid on;
    hold off;
    
    % 4. QQ-Plot
    figure('Name', ['QQ-Plot - ', nomi_titoli{i}]);
    qqplot(log_rendimenti);
    title(['QQ-Plot dei Log-Rendimenti (', nomi_titoli{i}, ')']);
    grid on;
end