(*==============================================================================
 * 组件名称 (Component)  : FC_DL_OscRealToFrac
 * 所属子库 (Sublibrary) : DL_Base ｜ 类型 (Type) : FC
 * 溯源 (Origin)         : 开源导入 · https://github.com/tkucic/brOscatLib ｜ 上游 oscatBasic.REAL_TO_FRAC ｜ 原 POU REAL_TO_FRAC ｜ commit brOscatLib-m ｜ License MIT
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

FUNCTION FC_DL_OscRealToFrac : BOOL (* Mathematical *) (* http://www.oscat.de/images/OSCATBasic/oscat_basic333_en.pdf#page=64 *)
	VAR_INPUT
		X : REAL; (* in einen Bruch umzuwandelnder Wert *)
		N : INT; (* maximale Größe des Nenners *)
	END_VAR
	VAR_IN_OUT
		RETVAL : FRACTION; (*Return value of the function*)
	END_VAR
	VAR
		temp : DINT; (* Merker für Berechnungen *)
		sign : BOOL; (* Vorzeichen vom Eingangswert *)
		X_gerundet : DINT; (* Wert von Bruch, auf ganze Zahl gerundet *)
		X_ohne_Nachkomma : REAL; (* Wert von Bruch, ohne Nachkommastellen *)
		Numerator : DINT := 1; (* Initialwert Zaehler  *)
		Denominator : DINT := 0; (* Initialwert Nenner *)
		Numerator_old : DINT := 0; (* Initialwert Zaehler der letzten Berechnung  *)
		Denominator_old : DINT := 1; (* Initialwert Zaehler der letzten Berechnung   *)
	END_VAR
    (*http://www.oscat.de/images/OSCATBasic/oscat_basic333_en.pdf#page=64*)
    IF X < 0.0 THEN
    	sign := TRUE;								(* Vorzeichen merken *)
    	X := ABS(X);								(* Absolutwert berechnen *)
    END_IF

    REPEAT
    	X_gerundet := REAL_TO_DINT(X);

    	(* Zaehler berechnen *)
    	temp := Numerator * X_gerundet + Numerator_old;		(* Zaehler um Vorkammawert erweitern *)
    	Numerator_old := Numerator;							(* Zaehler der letzten Berechnung speichern *)
    	Numerator := temp;									(* Zaehler dieser Berechnung speichern *)

    	(* Nenner berechnen *)
    	temp := Denominator * X_gerundet + Denominator_old;	(* Nenner um Vorkammawert erweitern *)
    	Denominator_old := Denominator;						(* Nenner der letzten Berechnung speichern *)
    	Denominator := temp;								(* Nenner dieser Berechnung speichern *)

    	(* Restwert berechnen *)
    	X_ohne_Nachkomma := DINT_TO_REAL(X_gerundet);
    	IF X = X_ohne_Nachkomma THEN						(* Bruch geht ohne Rest auf *)
    		IF ABS(Denominator) <= N THEN						(* kein Rundungsfehler *)
    			Numerator_old := Numerator;					(* Numerator_old wird von Funktion zurückgegeben *)
    			Denominator_old := Denominator;			(* Denominator_old wird von Funktion zurückgegeben *)
    		END_IF
    		EXIT;											(* keine weitere Berechnung notwendig *)
    	ELSE
    		X := 1.0 / (X - X_ohne_Nachkomma);				(* Kehrwert vom Rest -> Neuer Bruch *)
    	END_IF

    UNTIL
    	ABS(Denominator) > N
    END_REPEAT

    (* correct sign if X was negative *)
    IF sign THEN
    	RETVAL.NUMERATOR := -1 * ABS(DINT_TO_INT(Numerator_old));
    ELSE
    	RETVAL.NUMERATOR :=  ABS(DINT_TO_INT(Numerator_old));
    END_IF
    RETVAL.DENOMINATOR := ABS(DINT_TO_INT(Denominator_old));
    FC_DL_OscRealToFrac:=TRUE;

    (* revision history
    hm		19. jan. 2011	rev 1.0
    	original version

    ad		06. apr. 2011	rev 1.1
    	optimized FC_DL_OscCode
    *)
END_FUNCTION
