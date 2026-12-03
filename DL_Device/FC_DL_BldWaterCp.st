(*==============================================================================
 * 组件名称 (Component)  : FC_DL_BldWaterCp
 * 类型 (Type)           : FC
 * 溯源 (Origin)         : 开源导入 · https://github.com/tkucic/brOscatLib
 *                         上游 oscat ｜ 原 POU WATER_CP ｜ License MIT
 * 装配说明 (Assembly)   : 声明(.fun)+实现体(.st)+TYPE(.typ)+常量(.var) 四合一，
 *                         并递归内联所依赖上游 POU（1 个：LINEAR_INT）、
 *                         全局常量（0 个）
 *                         → 本件**零跨件引用、可独立编译、可独立交付**
 * 适配范围 (Scope)      : 仅做命名规范化、依赖内联与可移植性改写，算法保持上游原样
 * 版本 (Version)        : 1.2.0 ｜ 轮次 (Round) : IMPORT-v1
 * 免责 (Notice)         : 版权归上游作者，按 MIT 条款使用
 *============================================================================*)
FUNCTION FC_DL_OscLinearInt : REAL (* Functions *) (* http://www.oscat.de/images/OSCATBasic/oscat_basic333_en.pdf#page=101 *)
	VAR_INPUT
		X : REAL;
		XY : ARRAY[1..20,0..1] OF REAL;
		PTS : INT;
	END_VAR
	VAR
		i : INT;
	END_VAR
    (*http://www.oscat.de/images/OSCATBasic/oscat_basic333_en.pdf#page=101*)
    (*make sure n is bound within the array size *)
    PTS := MIN(PTS,20);

    (* calculate the linear segement interpolation *)
    i := 2;
    (* search for segment and calculate output
    	below and above the defined segments we interpolate the last segment *)
    WHILE (i < PTS) AND (XY[i,0] < X) DO
    	i := i + 1;
    END_WHILE

    (* calculate the output value on the corresponding segment coordinates *)
    FC_DL_OscLinearInt := ((XY[i,1] - XY[i-1,1]) * X - XY[i,1] * XY[i-1,0] + XY[i-1,1] * XY[i,0]) / (XY[i,0] - XY[i-1,0]);

    (* revision history
    hm	7. oct 2007		rev 1.0
    	original version

    hm	27 dec 2007		rev 1.1
    	changed FC_DL_OscCode for better performance
    *)

END_FUNCTION

FUNCTION FC_DL_BldWaterCp : REAL (* HLK *)(* http://www.oscat.de/images/OSCATBasic/oscat_basic333_en.pdf#page=452 *)
    VAR_INPUT 
        T : REAL;
    END_VAR
    VAR 
        Pts : INT := 10;
        data : ARRAY[1..20, 0..1] OF REAL := [0, 4.228, 5, 4.2, 10, 4.188, 15, 4.184, 50, 4.181, 60, 4.183, 70, 4.187, 80, 4.194, 90, 4.204, 100, 4.22];
    END_VAR
    (*http://www.oscat.de/images/OSCATBasic/oscat_basic333_en.pdf#page=452*)
    FC_DL_BldWaterCp := FC_DL_OscLinearInt(T, data, Pts);


    (*
        °C - die Celsius-Temperatur in Grad Celsius
        v – das spezifische Volumen in Kubikdezimeter je Kilogramm dm³/kg
        h – die spezifische Enthalpie in Kilojoule je Kilogramm 	kJ/kg
        u – die spezifische Innere Energie in Kilojoule je Kilogramm 	kJ/kg
        s – die spezifische Entropie in Kilojoule je Kilogramm mal Kelvin 	kJ/(kg·K)
        cp - die spezifische Wärmekapazität bei konstantem Druck in Kilojoule je Kilogramm mal Kelvin 	kJ/(kg·K)
        Y – Volumenausdehnungskoeffizient in 10-3 durch Kelvin  10-3/K
        L – Wärmeleitfähigkeit in Milliwatt je FB_DL_OscMeter mal Kelvin  mW / (m·K) 
        n – Viskosität in Mikropascal mal Sekunde uPa·s 	
        s ? – Oberflächenspannung in Millinewton je FB_DL_OscMeter  mN/m


    °C 		v 				h 			u 		s 			cp 		Y 		L		n		s	
    -20		1,006580	
    0 		1,000160 		0,06 		-0,04 	-0,0001 	4,228 	-0,080 	561,0 	1792 	75,65
    4		1,000028
    5 		1,0000 		21,1 		21,0 	0,076 		4,200 	0,011 	570,6 	1518 	74,95
    10 		1,0003 		42,1 		42,0 	0,151 		4,188 	0,087 	580,0 	1306 	74,22
    15 		1,0009 		63,0 		62,9 	0,224 		4,184 	0,152 	589,4 	1137 	73,49
    20 		1,001797 		83,9 		83,8 	0,296 		4,183 	0,209 	598,4 	1001 	72,74
    25 		1,0029 		104,8 		104,7 	0,367 		4,183 	0,259 	607,2 	890,4 	71,98
    30 		1,0044 		125,8 		125,7 	0,437 		4,183 	0,305 	615,5 	797,7 	71,20
    35 		1,0060 		146,7 		146,6 	0,505 		4,183 	0,347 	623,3 	719,6 	70,41
    40 		1,007842 		167,58 	167,5 	0,572 		4,182 	0,386 	630,6 	653,3 	69,60
    45 		1,0099 		188,5 		188,4 	0,638 		4,182 	0,423 	637,3 	596,3 	68,78
    50 		1,0121 		209,4 		209,3 	0,704 		4,181 	0,457 	643,6 	547,1 	67,95
    60 		1,017089 		251,2 		251,1 	0,831 		4,183 	0,522 	654,4 	466,6 	66,24
    70 		1,0227 		293,1 		293,0 	0,955 		4,187 	0,583 	663,1 	404,1 	64,49
    80 		1,029027 		335,0 		334,9 	1,075 		4,194 	0,640 	670,0 	354,5 	62,68
    90 		1,0359 		377,0 		376,9 	1,193 		4,204 	0,696 	675,3 	314,6 	60,82
    99,63 	1,0431 		417,5 		417,4 	1,303 		4,217 	0,748 	679,0 	283,0 	58,99
    100	1,043453		419,1

    Stoffdaten von Wasser Quelle Wickipedia

    Wasser hat unter Normaldruck seine größte Dichte von 1000 Kilogramm pro Kubikmeter bei 3,98 °C und zeigt damit eine Dichteanomalie. 
    Diese besteht darin, dass sich Wasser unterhalb von 3,98 °C bei weiterer Temperaturverringerung, auch beim Wechsel zum festen 
    Aggregatzustand, wieder ausdehnt, was man nur von wenigen Stoffen kennt. Die derzeit genauesten publizierten Werte für die maximale 
    Dichte liegen bei (999,974950 ± 0,00084) kg/m³ und bei (3,983 ± 0,00067) °C für die Temperatur, bei der dieser Wert erreicht wird. 
    Die Werte stellen einen Mittelwert der von verschiedenen physikalischen Instituten veröffentlichten Zahlen dar (Stand 2001).

    Die Berechnung der Dichte von luftfreiem Wasser DLF in Abhängigkeit von der Temperatur T ([T] = °C) kann mit Hilfe der folgenden 
    Virialgleichung erfolgen:
    : \frac{D_{\rm LF}}{\rm g/l} = \frac{a_0 + a_1 T + a_2 T2 + a_3 T3 + a_4 T4 + a_5 T5}{1 + b T}.
    mit den Koeffizienten: a0 = 999,83952; a1 = 16,952577 (°C)-1; a2 = -7,9905127·10-3 (°C)-2; a3 = -4,6241757·10-5 (°C)-3; 
    a4 = 1,0584601·10-7 (°C)-4; a5 = -2,8103006·10-10 (°C)-5 und b = 0,0168872. 
    Für die Berechnung der Dichte von luftgesättigtem Wasser korrigiert man den Wert nach 
    DLG/(g/l) = DLF/(g/l) - 0,004612 + 0,000106 (°C)-1·T. (Quelle: PTB-Mitteilungen 100/3-90)

    *)

    (* revision history

    hm	29.10.2007	rev 1.0
    	original version

    hm	27. dec 2007	rev 1.1
    	increased accuracy

    hm	13. mar. 2009	rev 1.2
    	real constants updated to new systax using dot

    *)

END_FUNCTION
