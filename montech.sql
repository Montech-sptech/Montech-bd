CREATE DATABASE IF NOT EXISTS montech;

USE montech;

CREATE TABLE empresa (
  idEmpresa INT NOT NULL AUTO_INCREMENT,
  razaoSocial VARCHAR(200) NOT NULL,
  cnpj CHAR(14) NOT NULL,
  email VARCHAR(200),
  cep CHAR(8),
  numero VARCHAR(10),
  statusAtividade TINYINT NOT NULL DEFAULT 1,
  PRIMARY KEY (idEmpresa),
  UNIQUE KEY uq_empresa_cnpj (cnpj)
);

CREATE TABLE aeroporto (
  idAeroporto INT NOT NULL AUTO_INCREMENT,
  nome VARCHAR(100) NOT NULL,
  codigoAeroporto VARCHAR(10) NOT NULL,
  statusAtividade TINYINT NOT NULL DEFAULT 1,
  gastoVariavelPretendido DECIMAL(10,2) DEFAULT NULL,
  urlJira VARCHAR(255) NOT NULL,
  emailJira VARCHAR(255) NOT NULL,
  tokenJira VARCHAR(255) NOT NULL,
  fkEmpresa INT NOT NULL,
  PRIMARY KEY (idAeroporto),
  UNIQUE KEY uq_aeroporto_empresa_codigo (fkEmpresa, codigoAeroporto),
  CONSTRAINT fk_aeroporto_empresa FOREIGN KEY (fkEmpresa)
    REFERENCES empresa (idEmpresa)
);

CREATE TABLE cargo (
  idCargo INT NOT NULL AUTO_INCREMENT,
  nome VARCHAR(100) NOT NULL,
  descricao VARCHAR(250),
  statusAtividade TINYINT NOT NULL DEFAULT 1,
  empresa_idEmpresa INT NOT NULL,
  PRIMARY KEY (idCargo),
  UNIQUE KEY uq_cargo_nome (nome),
  CONSTRAINT fk_cargo_empresa FOREIGN KEY (empresa_idEmpresa)
    REFERENCES empresa (idEmpresa)
);

CREATE TABLE permissao (
  idPermissao INT NOT NULL AUTO_INCREMENT,
  nome VARCHAR(100) NOT NULL,
  descricao VARCHAR(250),
  PRIMARY KEY (idPermissao),
  UNIQUE KEY uq_permissao_nome (nome)
);

CREATE TABLE componente (
  idComponente INT NOT NULL AUTO_INCREMENT,
  nomeComponente VARCHAR(100) NOT NULL,
  unidadeMedida VARCHAR(30) NOT NULL,
  nomeCodigo VARCHAR(50) NOT NULL,
  PRIMARY KEY (idComponente),
  UNIQUE KEY uq_componente_nome (nomeComponente)
);

CREATE TABLE servidor (
  idServidor INT NOT NULL AUTO_INCREMENT,
  token VARCHAR(32) UNIQUE NOT NULL,
  nomeServidor VARCHAR(100) NOT NULL,
  sistemaOperacional VARCHAR(100) NOT NULL,
  intervaloColeta INT DEFAULT NULL,
  statusAtividade TINYINT NOT NULL DEFAULT 0,
  fkAeroporto INT NOT NULL,
  PRIMARY KEY (idServidor),
  CONSTRAINT fk_servidor_aeroporto FOREIGN KEY (fkAeroporto)
    REFERENCES aeroporto (idAeroporto),
  CONSTRAINT ck_servidor_intervalo
    CHECK (intervaloColeta IS NULL OR intervaloColeta > 0)
);

CREATE TABLE usuario (
  idUsuario INT NOT NULL AUTO_INCREMENT,
  nome VARCHAR(100) NOT NULL,
  email VARCHAR(200) NOT NULL,
  senha VARCHAR(50) NOT NULL,
  cpf CHAR(11) NOT NULL,
  telefone VARCHAR(20),
  statusAtividade TINYINT NOT NULL DEFAULT 1,
  fkCargo INT NOT NULL,
  fkAeroporto INT NOT NULL,
  PRIMARY KEY (idUsuario),
  UNIQUE KEY uq_usuario_email (email),
  UNIQUE KEY uq_usuario_cpf (cpf),
  CONSTRAINT fk_usuario_cargo FOREIGN KEY (fkCargo)
    REFERENCES cargo (idCargo),
  CONSTRAINT fk_usuario_aeroporto FOREIGN KEY (fkAeroporto)
    REFERENCES aeroporto (idAeroporto)
);

CREATE TABLE servidorcomponente (
  idServidorComponente INT NOT NULL AUTO_INCREMENT,
  fkServidor INT NOT NULL,
  fkComponente INT NOT NULL,
  limiteAtencao DECIMAL(10,2),
  limiteCritico DECIMAL(10,2),
  PRIMARY KEY (idServidorComponente),
  UNIQUE KEY uq_servidor_componente_instancia
    (fkServidor, fkComponente),
  CONSTRAINT fk_servidorcomponente_servidor FOREIGN KEY (fkServidor)
    REFERENCES servidor (idServidor),
  CONSTRAINT fk_servidorcomponente_componente FOREIGN KEY (fkComponente)
    REFERENCES componente (idComponente),
  CONSTRAINT ck_servidorcomponente_limites CHECK (
    limiteAtencao IS NULL OR limiteCritico IS NULL
    OR limiteAtencao <= limiteCritico
  )
);

CREATE TABLE chamado (
  idChamado INT NOT NULL AUTO_INCREMENT,
  titulo VARCHAR(200) NOT NULL,
  descricao VARCHAR(255) NOT NULL,
  statusChamado ENUM('ABERTO', 'FECHADO') NOT NULL DEFAULT 'ABERTO',
  tipoChamado ENUM('ATENCAO', 'CRITICO') NOT NULL DEFAULT 'ATENCAO',
  linkJira VARCHAR(500) NOT NULL,
  valorMedio DECIMAL(10,2),
  dt_inicio DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
  dt_fim DATETIME,
  dt_envio_bronze_aberto DATETIME NULL,
  dt_envio_bronze_fechado DATETIME NULL,
  dt_notificacao_sns DATETIME NULL,
  fkServidorComponente INT NOT NULL,
  PRIMARY KEY (idChamado, fkServidorComponente),
  CONSTRAINT fk_chamado_servidorcomponente FOREIGN KEY (fkServidorComponente)
    REFERENCES servidorcomponente (idServidorComponente),
  CONSTRAINT ck_chamado_datas CHECK (
    dt_fim IS NULL OR dt_fim >= dt_inicio
  )
);

CREATE TABLE cargopermissao (
  idCargoPermissao INT NOT NULL AUTO_INCREMENT,
  fkCargo INT NOT NULL,
  fkPermissao INT NOT NULL,
  dataConcessao DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
  PRIMARY KEY (idCargoPermissao),
  UNIQUE KEY uq_cargopermissao (fkCargo, fkPermissao),
  CONSTRAINT fk_cargopermissao_cargo FOREIGN KEY (fkCargo)
    REFERENCES cargo (idCargo),
  CONSTRAINT fk_cargopermissao_permissao FOREIGN KEY (fkPermissao)
    REFERENCES permissao (idPermissao)
);

CREATE TABLE visualizacao (
  idVisualizacao INT NOT NULL AUTO_INCREMENT,
  fkUsuario INT NOT NULL,
  fkServidor INT NOT NULL,
  dataInicioAcesso DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
  dataFimAcesso DATETIME,
  PRIMARY KEY (idVisualizacao),
  UNIQUE KEY uq_visualizacao_usuario_servidor (fkUsuario, fkServidor),
  CONSTRAINT fk_visualizacao_usuario FOREIGN KEY (fkUsuario)
    REFERENCES usuario (idUsuario),
  CONSTRAINT fk_visualizacao_servidor FOREIGN KEY (fkServidor)
    REFERENCES servidor (idServidor),
  CONSTRAINT ck_visualizacao_periodo CHECK (
    dataFimAcesso IS NULL OR dataFimAcesso >= dataInicioAcesso
  )
);

CREATE TABLE usuarionotificacao (
  idUsuarioNotificacao INT NOT NULL AUTO_INCREMENT,
  fkUsuario INT NOT NULL,
  emailInscrito VARCHAR(200) NOT NULL,
  fkAeroportoInscrito INT NOT NULL,
  subscriptionArn VARCHAR(256) NULL,
  statusInscricao ENUM('PENDENTE', 'CONFIRMADA', 'CANCELADA') NOT NULL DEFAULT 'PENDENTE',
  dt_solicitacao DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
  dt_confirmacao DATETIME NULL,
  PRIMARY KEY (idUsuarioNotificacao),
  UNIQUE KEY uq_usuarionotificacao_usuario (fkUsuario),
  CONSTRAINT fk_usuarionotificacao_usuario FOREIGN KEY (fkUsuario)
    REFERENCES usuario (idUsuario),
  CONSTRAINT fk_usuarionotificacao_aeroporto FOREIGN KEY (fkAeroportoInscrito)
    REFERENCES aeroporto (idAeroporto)
);

-- ------------------------------------------------------------
-- EMPRESA (ids 1 e 2)
-- ------------------------------------------------------------
INSERT INTO empresa (razaoSocial, cnpj, email, cep, numero, statusAtividade) VALUES
('Aeroportos Paulistas S.A.',    '11222333000181', 'contato@aeroportospaulistas.com.br', '01310100', '1578', 1),  -- 1
('Campinas Aero Operações LTDA', '45723174000110', 'ti@campinasaero.com.br',             '13054750', '300',  1);  -- 2

-- ------------------------------------------------------------
-- AEROPORTO (ids 1 a 3) -> fkEmpresa
-- ------------------------------------------------------------
INSERT INTO aeroporto (nome, codigoAeroporto, statusAtividade, gastoVariavelPretendido, urlJira, emailJira, tokenJira, fkEmpresa) VALUES
('Aeroporto Internacional de Guarulhos', 'GRU', 1, 10000.00, "https://montechsd.atlassian.net", "botmontech@protonmail.com", "ATATT3xFfGF0MWo_zxNbNrvWLE8wpvRB55h4rCyyNi6sECykHLR_yjItk9siiVcZ8iKrBWsWx21-UlRgeKEDexxvERCGRC7nKLfky_i-rvl9kL0DBDS1EIQ5bBoVTHMvksNY_uoZ9_YRkBBe_y_cyPe_HRPlsGTpK8VmSBM49qJCK3zbi3zwxSY=0F6A4BB3" ,1),  -- 1 (Aeroportos Paulistas)
('Aeroporto de Congonhas',               'CGH', 1, 5000.00, "https://montechsd.atlassian.net", "botmontech@protonmail.com", "ATATT3xFfGF0MWo_zxNbNrvWLE8wpvRB55h4rCyyNi6sECykHLR_yjItk9siiVcZ8iKrBWsWx21-UlRgeKEDexxvERCGRC7nKLfky_i-rvl9kL0DBDS1EIQ5bBoVTHMvksNY_uoZ9_YRkBBe_y_cyPe_HRPlsGTpK8VmSBM49qJCK3zbi3zwxSY=0F6A4BB3" ,1),  -- 2 (Aeroportos Paulistas)
('Aeroporto Internacional de Viracopos', 'VCP', 1, 7000.00, "https://montechsd.atlassian.net", "botmontech@protonmail.com", "ATATT3xFfGF0MWo_zxNbNrvWLE8wpvRB55h4rCyyNi6sECykHLR_yjItk9siiVcZ8iKrBWsWx21-UlRgeKEDexxvERCGRC7nKLfky_i-rvl9kL0DBDS1EIQ5bBoVTHMvksNY_uoZ9_YRkBBe_y_cyPe_HRPlsGTpK8VmSBM49qJCK3zbi3zwxSY=0F6A4BB3" ,2);  -- 3 (Campinas Aero)

-- ------------------------------------------------------------
-- CARGO (ids 1 a 5) -> empresa_idEmpresa
-- ------------------------------------------------------------
INSERT INTO cargo (nome, descricao, statusAtividade, empresa_idEmpresa) VALUES
('Administrador',              'Acesso total: gerencia usuários, servidores, limites e relatórios',       1, 1),  -- 1
('Analista de Infraestrutura', 'Configura servidores e limites e acompanha a saúde da infraestrutura',    1, 1),  -- 2
('Operador de Monitoramento',  'Acompanha os painéis em tempo real e sinaliza incidentes',                1, 1),  -- 3
('Gerente de TI',              'Responsável pela área de TI do aeroporto, gestão de equipe e relatórios', 1, 2),  -- 4
('Técnico de Campo',           'Realiza manutenção e cadastro físico dos servidores',                     1, 2);  -- 5

-- ------------------------------------------------------------
-- PERMISSAO (ids 1 a 7)
-- ------------------------------------------------------------
INSERT INTO permissao (nome, descricao) VALUES
('VISUALIZAR_DASHBOARD',         'Permite visualizar os painéis de monitoramento'),                         -- 1
('GERENCIAR_SERVIDORES',         'Permite cadastrar, editar e desativar servidores'),                       -- 2
('GERENCIAR_USUARIOS',           'Permite cadastrar, editar e desativar usuários'),                         -- 3
('CONFIGURAR_LIMITES',           'Permite definir os limites de atenção e crítico dos componentes'),      -- 4
('EXPORTAR_RELATORIOS',          'Permite gerar e exportar relatórios de desempenho'),                      -- 5
('VISUALIZAR_DASHBOARD_GESTOR',  'Permite visualizar o painel gerencial'),                                  -- 6
('RECEBER_NOTIFICACAO_EMAIL',    'Permite receber por e-mail a notificacao de abertura de chamados');      -- 7

-- ------------------------------------------------------------
-- CARGOPERMISSAO -> (fkCargo, fkPermissao)
-- ------------------------------------------------------------
INSERT INTO cargopermissao (fkCargo, fkPermissao) VALUES
-- Administrador: tudo
(1, 1), (1, 2), (1, 3), (1, 4), (1, 5), (1, 6),
-- Analista de Infraestrutura: dashboard, servidores, limites, relatórios e notificação por e-mail
(2, 1), (2, 2), (2, 4), (2, 5), (2, 7),
-- Operador de Monitoramento: só dashboard
(3, 1), (3, 7),
-- Gerente de TI: dashboard, usuários, limites, relatórios, painel gestor e notificação por e-mail
(4, 1), (4, 3), (4, 4), (4, 5), (4, 6),
-- Técnico de Campo: dashboard e servidores
(5, 1), (5, 2), (5, 7);

-- ------------------------------------------------------------
-- USUARIO (ids 1 a 5) -> fkCargo, fkAeroporto
-- Senha em texto puro porque o coletor compara senha = %s direto.
-- Cargo e aeroporto sempre da mesma empresa.
-- ------------------------------------------------------------
INSERT INTO usuario (nome, email, senha, cpf, telefone, statusAtividade, fkCargo, fkAeroporto) VALUES
('Carlos Silva',      'carlos.silva@aeroportospaulistas.com.br',  'Admin@123',    '11144477735', '11987654321', 1, 1, 1),
('Mariana Souza',     'mariana.souza@aeroportospaulistas.com.br', 'Analista@123', '52998224725', '11976543210', 1, 2, 1),
('Rafael Lima',       'rafael.lima@aeroportospaulistas.com.br',   'Operador@123', '39053344705', '11965432109', 1, 3, 2),
('Fernanda Oliveira', 'fernanda.oliveira@campinasaero.com.br',    'Gerente@123',  '16899535009', '19987654321', 1, 4, 3),
('João Pereira',      'joao.pereira@campinasaero.com.br',         'Tecnico@123',  '71428793860', '19976543210', 1, 5, 3);

-- ------------------------------------------------------------
-- COMPONENTE (ids 1 a 13)
-- "codigo" = expressão Python executada pelo eval() do coletor
-- "nomeCodigo" = nome da coluna no CSV
-- ------------------------------------------------------------
INSERT INTO componente (nomeComponente, unidadeMedida, nomeCodigo) VALUES
('Uso de CPU (Geral)', 'porcentagem', 'UsoCPU_Geral'),
('Uso de RAM', 'porcentagem', 'UsoRAM'),
('Swap In', 'bytes', 'Swap_In'),
('Swap Out', 'bytes', 'Swap_Out'),
('Uso de Disco', 'porcentagem', 'UsoDisco'),
('Leitura de Disco', 'bytes', 'Disco_Read_Bytes'),
('Escrita de Disco', 'bytes', 'Disco_Write_Bytes'),
('Rede - Bytes Enviados', 'bytes', 'Rede_Bytes_Enviados'),
('Rede - Bytes Recebidos', 'bytes', 'Rede_Bytes_Recebidos'),
('Rede - Pacotes Enviados', 'pacotes', 'Rede_Pacotes_Enviados'),
('Rede - Pacotes Recebidos', 'pacotes', 'Rede_Pacotes_Recebidos'),
('Temperatura da CPU', 'celsius', 'Temperatura_CPU'),
('Processos Ativos', 'processos', 'Qtd_Processos');

-- ------------------------------------------------------------
-- SERVIDOR (ids 1 a 5) -> fkAeroporto
-- token com exatamente 32 caracteres; intervaloColeta em segundos (NULL = padrão)
-- ------------------------------------------------------------
INSERT INTO servidor (token, nomeServidor, sistemaOperacional, intervaloColeta, statusAtividade, fkAeroporto) VALUES
('3b12f1df-5232-4df4-8d48-64a938c2', 'SDV-GRU-01', 'linux', 3, 1, 1),  -- 1 GRU (servidor de teste)
('5d2e8b7a1c4f4963b0a7e21f9c6d3a85', 'SPA-GRU-01', 'windows', 3, 1, 1),  -- 2 GRU
('9b7c3e5f2a1d48c6847f0e3b6a2d1c90', 'AIS-CGH-01', 'windows', 3, 1, 2),  -- 3 CGH
('c4e1a7b92d3f45068e9a1b7c5d3f2e64', 'SPA-VCP-01', 'linux', 3, 1, 3),  -- 4 VCP
('a7f3c9e21b5d4680a2c7f1e9b6d3a485', 'SDV-GRU-02', 'linux', 3, 1, 1);  -- 5 TUDO

-- ------------------------------------------------------------
-- SERVIDORCOMPONENTE -> (fkServidor, fkComponente, limiteAtencao, limiteCritico)
-- Limite NULL = métrica sem limite (lista por core, contadores acumulados...)
-- ------------------------------------------------------------
INSERT INTO servidorcomponente (fkServidor, fkComponente, limiteAtencao, limiteCritico) VALUES
-- Servidor 1 (SDV-GRU-01): todos os 13 componentes
(1, 1,  70.00,  90.00),   -- Uso de CPU (Geral)
(1, 2,  75.00,  90.00),   -- Uso de RAM
(1, 3,  80.00,  90.00),   -- Swap In
(1, 4,  80.00,  90.00),   -- Swap Out
(1, 5,  80.00,  95.00),   -- Uso de Disco
(1, 6,  80.00,  90.00),   -- Leitura de Disco
(1, 7,  80.00,  90.00),   -- Escrita de Disco
(1, 8,  80.00,  90.00),   -- Rede - Bytes Enviados
(1, 9,  80.00,  90.00),   -- Rede - Bytes Recebidos
(1, 10, 0.00,   0.00),    -- Rede - Pacotes Enviados
(1, 11, 0.00,   0.00),    -- Rede - Pacotes Recebidos
(1, 12, 70.00,  85.00),   -- Temperatura da CPU
(1, 13, 300.00, 500.00),  -- Processos Ativos

-- Servidor 2 (SPA-GRU-01): todos os 13 componentes
(2, 1,  70.00,  90.00),   -- Uso de CPU (Geral)
(2, 2,  80.00,  90.00),   -- Uso de RAM
(2, 3,  0.00,   0.00),    -- Swap In
(2, 4,  0.00,   0.00),    -- Swap Out
(2, 5,  80.00,  95.00),   -- Uso de Disco
(2, 6,  80.00,  90.00),   -- Leitura de Disco
(2, 7,  80.00,  90.00),   -- Escrita de Disco
(2, 8,  0.00,   0.00),    -- Rede - Bytes Enviados
(2, 9,  80.00,  90.00),   -- Rede - Bytes Recebidos
(2, 10, 0.00,   0.00),    -- Rede - Pacotes Enviados
(2, 11, 0.00,   0.00),    -- Rede - Pacotes Recebidos
(2, 12, 70.00,  85.00),   -- Temperatura da CPU
(2, 13, 300.00, 500.00),  -- Processos Ativos

-- Servidor 3 (AIS-CGH-01): todos os 13 componentes
(3, 1,  70.00,  90.00),   -- Uso de CPU (Geral)
(3, 2,  80.00,  92.00),   -- Uso de RAM
(3, 3,  0.00,   0.00),    -- Swap In
(3, 4,  0.00,   0.00),    -- Swap Out
(3, 5,  80.00,  95.00),   -- Uso de Disco
(3, 6,  80.00,  90.00),   -- Leitura de Disco
(3, 7,  80.00,  90.00),   -- Escrita de Disco
(3, 8,  80.00,  90.00),   -- Rede - Bytes Enviados
(3, 9,  80.00,  90.00),   -- Rede - Bytes Recebidos
(3, 10, 0.00,   0.00),    -- Rede - Pacotes Enviados
(3, 11, 0.00,   0.00),    -- Rede - Pacotes Recebidos
(3, 12, 70.00,  85.00),   -- Temperatura da CPU
(3, 13, 300.00, 500.00),  -- Processos Ativos

-- Servidor 4 (SPA-VCP-01): todos os 13 componentes
(4, 1,  70.00,  90.00),   -- Uso de CPU (Geral)
(4, 2,  80.00,  92.00),   -- Uso de RAM
(4, 3,  0.00,   0.00),    -- Swap In
(4, 4,  0.00,   0.00),    -- Swap Out
(4, 5,  85.00,  95.00),   -- Uso de Disco
(4, 6,  80.00,  90.00),   -- Leitura de Disco
(4, 7,  80.00,  90.00),   -- Escrita de Disco
(4, 8,  0.00,   0.00),    -- Rede - Bytes Enviados
(4, 9,  0.00,   0.00),    -- Rede - Bytes Recebidos
(4, 10, 0.00,   0.00),    -- Rede - Pacotes Enviados
(4, 11, 0.00,   0.00),    -- Rede - Pacotes Recebidos
(4, 12, 70.00,  85.00),   -- Temperatura da CPU
(4, 13, 300.00, 500.00),  -- Processos Ativos

-- Servidor 5 (SDV-GRU-02): todos os 13 componentes
(5, 1,  70.00,  90.00),   -- Uso de CPU (Geral)
(5, 2,  75.00,  90.00),   -- Uso de RAM
(5, 3,  0.00,   0.00),    -- Swap In
(5, 4,  0.00,   0.00),    -- Swap Out
(5, 5,  80.00,  95.00),   -- Uso de Disco
(5, 6,  0.00,   0.00),    -- Leitura de Disco
(5, 7,  0.00,   0.00),    -- Escrita de Disco
(5, 8,  0.00,   0.00),    -- Rede - Bytes Enviados
(5, 9,  0.00,   0.00),    -- Rede - Bytes Recebidos
(5, 10, 0.00,   0.00),    -- Rede - Pacotes Enviados
(5, 11, 0.00,   0.00),    -- Rede - Pacotes Recebidos
(5, 12, 70.00,  85.00),   -- Temperatura da CPU
(5, 13, 300.00, 500.00);  -- Processos Ativos

-- ------------------------------------------------------------
-- VISUALIZACAO -> (fkUsuario, fkServidor, dataInicioAcesso, dataFimAcesso)
-- dataFimAcesso NULL = acesso ainda ativo
-- Cada usuário só visualiza servidores da própria empresa.
-- ------------------------------------------------------------
INSERT INTO visualizacao (fkUsuario, fkServidor, dataInicioAcesso, dataFimAcesso) VALUES
(1, 1, '2026-09-01 08:00:00', NULL),                    -- Carlos  -> SDV-GRU-01
(1, 2, '2026-09-01 08:00:00', NULL),                    -- Carlos  -> SPA-GRU-01
(1, 3, '2026-09-01 08:00:00', NULL),                    -- Carlos  -> AIS-CGH-01
(2, 1, '2026-09-02 09:30:00', NULL),                    -- Mariana -> SDV-GRU-01
(2, 2, '2026-09-02 09:30:00', NULL),                    -- Mariana -> SPA-GRU-01
(3, 3, '2026-09-03 07:45:00', '2026-09-25 18:00:00'),   -- Rafael  -> AIS-CGH-01 (acesso encerrado)
(4, 4, '2026-09-05 10:15:00', NULL),                    -- Fernanda -> SPA-VCP-01
(5, 4, '2026-09-08 13:00:00', '2026-09-20 17:30:00');   -- João    -> SPA-VCP-01 (acesso encerrado)
