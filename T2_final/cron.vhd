library IEEE;
use IEEE.STD_LOGIC_1164.ALL;
use IEEE.STD_LOGIC_ARITH.ALL;
use IEEE.STD_LOGIC_UNSIGNED.ALL;

entity cron_dec is
	generic (CLOCK_FREQ : integer := 50_000_000 );
	port(
		carga, reset, clock, conta : in std_logic;
		chaves : in std_logic_vector(6 downto 0);
		an : out std_logic_vector(3 downto 0);
		dec_ddp : out std_logic_vector(7 downto 0)
	);

end cron_dec;

architecture cron_dec of cron_dec is
type ROM is array (0 to 99) of std_logic_vector (7 downto 0);
constant conv_to_BCD : ROM:=(
	"00000000", "00000001", "00000010", "00000011", "00000100",
	"00000101", "00000110", "00000111", "00001000", "00001001",
	"00010000", "00010001", "00010010", "00010011", "00010100",
	"00010101", "00010110", "00010111", "00011000", "00011001",
	"00100000", "00100001", "00100010", "00100011", "00100100",
	"00100101", "00100110", "00100111", "00101000", "00101001",
	"00110000", "00110001", "00110010", "00110011", "00110100",
	"00110101", "00110110", "00110111", "00111000", "00111001",
	"01000000", "01000001", "01000010", "01000011", "01000100",
	"01000101", "01000110", "01000111", "01001000", "01001001",
	"01010000", "01010001", "01010010", "01010011", "01010100",
	"01010101", "01010110", "01010111", "01011000", "01011001",
	"01100000", "01100001", "01100010", "01100011", "01100100",
	"01100101", "01100110", "01100111", "01101000", "01101001",
	"01110000", "01110001", "01110010", "01110011", "01110100",	
	"01110101", "01110110", "01110111", "01111000", "01111001",
	"10000000", "10000001", "10000010", "10000011", "10000100",
	"10000101", "10000110", "10000111", "10001000", "10001001",
	"10010000", "10010001", "10010010", "10010011", "10010100",
	"10010101", "10010110", "10010111", "10011000", "10011001"
	);

-- estados
type states is (REP, LOAD, COUNT);
signal EA, PE : states;

-- clock de 1 segundo
signal clock_1hz : std_logic; -- clock de 1hz -> 1s
signal contagem_clock : integer :=0; -- contagem de clocks

-- minuto e segundo atuais
signal min, seg : integer :=0;

-- sinais para os 4 displays de 7 segmentos 
signal Segundos_BCD, Minutos_BCD : std_logic_vector(7 downto 0);
signal d0, d1, d2, d3 : std_logic_vector(5 downto 0);

begin
	-- divisor de frequencia 
	divisor_freq : process(clock, reset)
	begin
		if reset = '1' then
		contagem_clock <= 0;
		clock_1hz <= '0';
		
		elsif clock 'event and clock='1' then
		-- se o clock nao estiver na metade da frequencia, contagem soma 1
			if contagem_clock /= (CLOCK_FREQ / 2 - 1) then -- -1 pois comeca em 0
				contagem_clock <= contagem_clock + 1;
		-- se chegar, inverte o clock e contagem reinicia
			else
				contagem_clock <= 0;
				clock_1hz <= not clock_1hz;
			end if;
		end if;
	end process;
	
	-- controle da maquina de estados
	control : process(reset, clock_1hz)
	begin
		if reset = '1' then
			EA <= REP;
		elsif clock_1hz 'event and clock_1hz='1' then
			EA <= PE;
		end if;
	end process;
	
	-- maquina de estados
	maq_estados : process(EA, carga, conta, min, seg)
	begin
		case EA is
			when REP =>
				if carga='1' then
					PE <= LOAD;
				else
					PE <= REP;
				end if;
				
			when LOAD =>
				if conta='1' then
					PE <= COUNT;
				else
					PE <= LOAD;
				end if;
			
			when COUNT =>
				if min = 0 and seg = 0 then -- retorna ao estado inicial quando o cronometro zerar
					PE <= REP;
				else
					PE <= COUNT;
				end if;
		end case;
	end process;
	
	-- decrementar os segundos
	cont_segundos : process(clock_1hz, reset)
	begin
		if reset = '1' then
			seg <= 0;
			
		elsif clock_1hz 'event and clock_1hz='1' then
			if EA = LOAD or EA = REP then -- se esta no estado inicial ou de "carregamento"
				seg <= 0; -- segundos vale inicialmente 0
				
			elsif EA = COUNT then
					if seg = 0 and min /= 0 then -- se segundos = 0 e min diferente de 0, ainda ha contagem
						 seg <= 59; -- segundos retorna para 59
					elsif seg = 0 and min = 0 then -- garantia que quando zerar, permanece zerado
						seg <= 0;
					else
						 seg <= seg - 1; -- se ainda tem o que contar, diminui segundo
				end if;
			end if;
		end if;
	end process;
	
	-- decrementa os minutos
	cont_minutos : process(clock_1hz, reset)
	begin
		if reset = '1' then
			min <= 0;
		
		elsif clock_1hz 'event and clock_1hz='1' then
			if EA = LOAD then -- no estado de "carregamento", converte o valor das chaves
				if conv_integer(chaves) >= 1 and conv_integer(chaves) <= 99 then -- para inteiro
					min <= conv_integer(chaves); -- e carrega minutos se estiver dentro do intervalo 1 a 99
				end if;
				
			elsif EA = COUNT then
				if seg = 0 and min /= 0 then -- se nao eh o primeiro ciclo,
                min <= min - 1; -- segundo = 0 e ha minuto para contar, diminui um de minuto
            end if;
			
			elsif EA = REP then -- no estado inicial, minutos vale 0
				min <= 0;
			end if;
		end if;
	end process;
	
	-- instanciação das ROMs
	Segundos_BCD <= conv_to_BCD(seg);
	Minutos_BCD <= conv_to_BCD(min);
	-- display driver
	d3 <= '1' & Minutos_BCD(7 downto 4) & '1'; -- dezena dos minutos
	d2 <= '1' & Minutos_BCD(3 downto 0) & '1'; -- unidade dos minutos
	d1 <= '1' & Segundos_BCD(7 downto 4) & '1'; -- dezena dos segundos
	d0 <= '1' & Segundos_BCD(3 downto 0) & '1'; -- unidade dos segundos

	display_driver : entity work.dspl_drv port map(
		clock => clock,
		reset => reset,
		d3 => d3,
		d2 => d2,
		d1 => d1,
		d0 => d0,
		an => an,
		dec_ddp => dec_ddp
	);
end cron_dec;