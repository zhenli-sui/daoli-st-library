(*==============================================================================
 * 组件名称 (Component)  : FC_DL_OscResPt
 * 所属子库 (Sublibrary) : DL_Base ｜ 类型 (Type) : FC
 * 溯源 (Origin)         : 开源导入 · https://github.com/tkucic/brOscatLib ｜ 上游 oscatBasic.RES_PT ｜ 原 POU RES_PT ｜ commit brOscatLib-m ｜ License MIT
 *                        适配说明：声明（.fun）+ 实现体（.st）+ 所需 TYPE（.typ）三合一装配，
 *                        仅做命名规范化，算法实现保持上游原样（可审计、可回溯）
 * 版本 (Version)        : 1.0.0 ｜ 轮次 (Round) : IMPORT-v1
 * 免责 (Notice)         : 版权归上游作者，按 MIT 条款使用
 *============================================================================*)
TYPE

    REAL2 :    STRUCT
        R1 : REAL; (* small value *)
        RX : REAL; (* big value *)
    END_STRUCT;
    CONSTANTS_LANGUAGE :    STRUCT
        DEFAULT : INT := 1; (* 1=english, 2=german 3=french *)
        LMAX : INT := 3;
        WEEKDAYS : ARRAY[1..3, 1..7] OF STRING[10] := ['Monday', 'Tuesday', 'Wednesday', 'Thursday', 'Friday', 'Saturday', 'Sunday', 'Montag', 'Dienstag', 'Mittwoch', 'Donnerstag', 'Freitag', 'Samstag', 'Sonntag', 'Lundi', 'Mardi', 'Mercredi', 'Jeudi', 'Vendredi', 'Samedi', 'Dimanche'];
        WEEKDAYS2 : ARRAY[1..3, 1..7] OF STRING[2] := ['Mo', 'Tu', 'We', 'Th', 'Fr', 'Sa', 'Su', 'Mo', 'Di', 'Mi', 'Do', 'Fr', 'Sa', 'So', 'Lu', 'Ma', 'Me', 'Je', 'Ve', 'Sa', 'Di'];
        MONTHS : ARRAY[1..3, 1..12] OF STRING[10] := ['January', 'February', 'March', 'April', 'May', 'June', 'July', 'August', 'September', 'October', 'November', 'December', 'Januar', 'Februar', 'März', 'April', 'Mai', 'Juni', 'Juli', 'August', 'September', 'Oktober', 'November', 'Dezember', 'Janvier', 'Février', 'mars', 'Avril', 'Mai', 'Juin', 'Juillet', 'Août', 'Septembre', 'Octobre', 'Novembre', 'Decembre'];
        MONTHS3 : ARRAY[1..3, 1..12] OF STRING[3] := ['Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec', 'Jan', 'Feb', 'Mrz', 'Apr', 'Mai', 'Jun', 'Jul', 'Aug', 'Sep', 'Okt', 'Nov', 'Dez', 'Jan', 'Fev', 'Mar', 'Avr', 'Mai', 'Jun', 'Jul', 'Aou', 'Sep', 'Oct', 'Nov', 'Dec'];
        DIRS : ARRAY[1..3, 0..15] OF STRING[3] := ['N', 'NNE', 'NE', 'ENE', 'E', 'ESE', 'SE', 'SSE', 'S', 'SSW', 'SW', 'WSW', 'W', 'WNW', 'NW', 'NNW', 'N', 'NNO', 'NO', 'ONO', 'O', 'OSO', 'SO', 'SSO', 'S', 'SSW', 'SW', 'WSW', 'W', 'WNW', 'NW', 'NNW', 'N', 'NNO', 'NO', 'ONO', 'O', 'OSO', 'SO', 'SSO', 'S', 'SSW', 'SW', 'WSW', 'W', 'WNW', 'NW', 'NNW'];
    END_STRUCT;
    CONSTANTS_LOCATION :    STRUCT
        DEFAULT : INT := 1; (* 1=germany, 2=austria 3=france 4=belgium-german 5= italien-Südtirol *)
        LMAX : INT := 5;
        LANGUAGE : ARRAY[1..5] OF INT := [2, 2, 3, 2, 2]; (* language spoken in the location *)
    END_STRUCT;
    CONSTANTS_MATH :    STRUCT
        PI : REAL := 3.1415926535897931; (* Kreiszahl PI *)
        PI2 : REAL := 6.2831853071795862; (* PI * 2 *)
        PI4 : REAL := 12.566370614359172; (* PI * 4 *)
        PI05 : REAL := 1.5707963267949; (* PI / 2 *)
        PI025 : REAL := 0.785398163397448; (* PI / 4 *)
        PI_INV : REAL := 0.318309886183791; (* 1 / PI *)
        E : REAL := 2.7182818284590451; (* Euler constant e *)
        E_INV : REAL := 0.367879441171442; (* 1 / e *)
        SQ2 : REAL := 1.4142135623731; (* Wurzel von 2 *)
        FACTS : ARRAY[0..12] OF DINT := [1, 1, 2, 6, 24, 120, 720, 5040, 40320, 362880, 3628800, 39916800, 479001600];
    END_STRUCT;
    CONSTANTS_PHYS :    STRUCT
        C : REAL := 299792458; (* Lichtgeschwindigkeit in m/s *)
        E : REAL := 1.60217653E-19; (* elementarladung in Colomb = A * s *)
        G : REAL := 9.80665; (* Erdbeschleunigung in m / s² *)
        T0 : REAL := -273.15; (* absoluter Nullpunkt in °C *)
        RU : REAL := 8.314472; (* Universelle Gaskonstante in J / (mol · K) *)
        PN : REAL := 101325; (* NormalDruck in Pa *)
    END_STRUCT;
    CONSTANTS_SETUP :    STRUCT
        EXTENDED_ASCII : BOOL := TRUE; (* setup Parameters *)
        CHARNAMES : ARRAY[1..4] OF STRING[253] := [';"&quot;&&amp;<&lt;>&gt;€&euro; &nbsp;¡&iexcl;¢&cent;£&pound;¤&curren;¥&yen;¦&brvbar;§&sect;¨&uml;©&copy;ª&ordf;«&laquo;¬&not;­&shy;®&reg;¯&macr;°&deg;±&plusmn;²&sup2;³&sup3;´&acute;µ&micro;¶&para;·&middot;¸&cedil;¹&sup1;º&ordm;»&raquo;¼&frac14;Û&Ucirc;',
		';¾&frac34;¿&iquest;À&Agrave;Á&Aacute;Â&Acirc;Ã&Atilde;Ä&Auml;Å&Aring;Æ&AElig;Ç&Ccedil;È&Egrave;É&Eacute;Ê&Ecirc;Ë&Euml;Ì&Igrave;Í&Iacute;Î&Icirc;Ï&Iuml;Ð&ETH;Ñ&Ntilde;Ò&Ograve;Ó&Oacute;Ô&Ocirc;Õ&Otilde;Ö&Ouml;×&times;Ø&Oslash;Ù&Ugrave;Ú&Uacute;½&frac12;',
		';Ü&Uuml;Ý&Yacute;Þ&THORN;ß&szlig;à&agrave;á&aacute;â&acirc;ã&atilde;ä&auml;å&aring;æ&aelig;ç&ccedil;è&egrave;é&eacute;ê&ecirc;ë&euml;ì&igrave;í&iacute;î&icirc;ï&iuml;ð&eth;ñ&ntilde;ò&ograve;ó&oacute;ô&ocirc;õ&otilde;ö&ouml;÷&divide;ø&oslash;ù&ugrave;',
		';ú&uacute;û&ucirc;ü&uuml;ý&yacute;þ&thorn;ÿ&yuml;'];
        MTH_OFS : ARRAY[1..12] OF INT := [0, 31, 59, 90, 120, 151, 181, 212, 243, 273, 304, 334];
        DECADES : ARRAY[0..8] OF REAL := [1, 10, 100, 1000, 10000, 100000, 1000000, 10000000, 100000000];
    END_STRUCT;
    TIMER_EVENT :    STRUCT
        TYP : BYTE;
        CHANNEL : BYTE;
        DAY : BYTE;
        START : TOD;
        DURATION : TIME;
        LAND : BYTE;
        LOR : BYTE;
        LAST : DT;
    END_STRUCT;
    FRACTION :    STRUCT
        NUMERATOR : INT;
        DENOMINATOR : INT;
    END_STRUCT;
    COMPLEX :    STRUCT
        re : REAL;
        im : REAL;
    END_STRUCT;
    VECTOR_3 :    STRUCT
        X : REAL;
        Y : REAL;
        Z : REAL;
    END_STRUCT;
    ESR_DATA :    STRUCT
        TYP : BYTE;
        ADRESS : STRING[10];
        DS : DT;
        TS : TIME;
        DATA : ARRAY[0..7] OF BYTE;
    END_STRUCT;
    CALENDAR :    STRUCT
        UTC : DT; (* world time UTC *)
        LOCAL_DT : DT; (* local time *)
        LOCAL_DATE : DATE; (* local date *)
        LOCAL_TOD : TOD; (* local time of day *)
        YEAR : INT; (* year of LDATE *)
        MONTH : INT; (* month of LDATE *)
        DAY : INT; (* day of LDATE *)
        WEEKDAY : INT; (* weekday of LDATE *)
        OFFSET : INT; (* Time Zone Offset for Local time in minutes *)
        DST_EN : BOOL; (* daylight savings time enable *)
        DST_ON : BOOL; (* true when daylight savings time os on *)
        NAME : STRING[5]; (* name of time zone *)
        LANGUAGE : INT; (* location number pls see location setup *)
        LONGITUDE : REAL; (* longitude of current location *)
        LATITUDE : REAL; (* latitude of current location *)
        SUN_RISE : TOD; (* sun_rise for current location *)
        SUN_SET : TOD; (* sun_set for current location *)
        SUN_MIDDAY : TOD; (* worldtime when sun stands at south position *)
        SUN_HEIGTH : REAL; (* suns heigth at midday, south position *)
        SUN_HOR : REAL; (* sun angle horizontal 0 = north in degrees *)
        SUN_VER : REAL; (* sun angle vertical above horizon in degrees *)
        NIGHT : BOOL; (* true between sun_set and sun_rise *)
        HOLIDAY : BOOL; (* true when holiday *)
        HOLY_NAME : STRING[30]; (* name of holiday *)
        WORK_WEEK : INT; (* current work week *)
    END_STRUCT;
    HOLIDAY_DATA :    STRUCT
        NAME : STRING[30];
        DAY : SINT;
        MONTH : SINT;
        USE : SINT;
    END_STRUCT;
    SDT :    STRUCT
        YEAR : INT;
        MONTH : INT;
        DAY : INT;
        WEEKDAY : INT;
        HOUR : INT;
        MINUTE : INT;
        SECOND : INT;
        MS : INT;
    END_STRUCT;

END_TYPE

FUNCTION FC_DL_OscResPt : REAL (* Sensor *) (* http://www.oscat.de/images/OSCATBasic/oscat_basic333_en.pdf#page=322 *)
	VAR_INPUT
		T : REAL;
		R0 : REAL;
	END_VAR
	VAR CONSTANT
		A : REAL := 0.00390802;
		B : REAL := -5.802E-07;
		C : REAL := -4.2735E-12;
	END_VAR
	VAR
		T2 : REAL;
	END_VAR
    (*http://www.oscat.de/images/OSCATBasic/oscat_basic333_en.pdf#page=322*)
    T2 := T * T;

    IF T >= 0.0 THEN
    	FC_DL_OscResPt := R0 * ( 1.0 + A * T + B * T2);
    ELSE
    	FC_DL_OscResPt := R0 * ( 1.0 + A * T + B * T2 + C * (T - 100.0) * T2 * T);
    END_IF



    (* revision history
    hm	4. aug. 2006	rev 1.1
    	original version

    hm	2. dec 2007	rev 1.2
    	changed FC_DL_OscCode for better performance

    hm	11. mar. 2009	rev 1.3
    	changed real constants to use dot syntax

    *)


    (*
     Auszug aus DIN 43760 für Pt100

    °C		R		°C		R		°C	R			°C		R			°C		R			°C		R

    -200 	18,49 	-100 	60,25 	0 	100,00 	100 	138,50 	200 	175,84 	300 	212,02
    -195 	20,65 	-95 	62,28 	5 	101,95 	105 	140,39 	205 	177,68 	305 	213,80
    -190 	22,80 	-90 	64,30 	10 	103,90 	110 	142,29 	210 	179,51 	310 	215,57
    -185 	24,94 	-85 	66,31 	15 	105,85 	115 	144,17 	215 	181,34 	315 	217,35
    -180 	27,08 	-80 	68,33 	20 	107,79 	120 	146,06 	220 	183,17 	320 	219,12
    -175 	29,20 	-75 	70,33 	25 	109,73 	125 	147,94 	225 	184,99 	325 	220,88
    -170 	31,32 	-70 	72,33 	30 	111,67 	130 	149,82 	230 	186,82 	330 	222,65
    -165 	33,43 	-65 	74,33 	35 	113,61 	135 	151,70 	235 	188,63 	335 	224,41
    -160 	35,33 	-60 	76,33 	40 	115,54 	140 	153,58 	240 	190,45 	340 	226,17
    -155 	37,63 	-55 	78,32 	45 	117,47 	145 	155,45 	245 	192,26 	345 	227,92
    -150 	39,71 	-50 	80,31 	50 	119,40 	150 	157,31 	250 	194,07 	350 	229,67
    -145 	41,79 	-45 	82,29 	55 	121,32 	155 	159,18 	255 	195,88 	355 	231,42
    -140 	43,87 	-40 	84,27 	60 	123,24 	160 	161,04 	260 	197,69 	360 	233,17
    -135 	45,94 	-35 	86,25 	65 	125,16 	165 	162,90 	265 	199,49 	365 	234,91
    -130 	48,00 	-30 	88,22 	70 	127,07 	170 	164,76 	270 	201,29 	370 	236,65
    -125 	50,06 	-25 	90,19 	75 	128,98 	175 	166,61 	275 	203,08 	375 	238,39
    -120 	52,11 	-20 	92,16 	80 	130,89 	180 	168,46 	280 	204,88 	380 	240,13
    -115 	54,15 	-15 	94,12 	85 	132,80 	185 	170,31 	285 	206,67 	385 	241,86
    -110 	56,19 	-10 	96,09 	90 	134,70 	190 	172,16 	290 	208,45 	390 	243,59
    -105 	58,22 	-5 		98,04 	95 	136,60 	195 	174,00 	295 	210,24 	395 	245,31

    *)
    (*
    revision history


    *)
END_FUNCTION
