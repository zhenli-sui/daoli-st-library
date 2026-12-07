(*==============================================================================
 * 组件名称 (Component)  : FC_DL_boscPOLYNOMINT
 * 类型 (Type)           : FC
 * 溯源 (Origin)         : 开源导入 · https://github.com/tkucic/brOscatLib ｜ 原 POU POLYNOM_INT ｜ License MIT
 *                         来源文件：oscatBasic/POLYNOM_INT.st
 * 装配说明 (Assembly)   : 声明段 + 实现体 + 所需 DUT(0) 合并为单文件
 * 适配范围 (Scope)      : 仅做命名规范化与 DUT 内联；剔除 TwinCAT 专有构造
 * 版本 (Version)        : 1.0.0 ｜ 轮次 (Round) : IMPORT-bosc
 * 免责 (Notice)         : 版权归上游作者，按 MIT 条款使用
 *============================================================================*)
FUNCTION POLYNOM_INT
    (*http://www.oscat.de/images/OSCATBasic/oscat_basic333_en.pdf#page=102*)
    (*make sure n is bound within the array size *)
    PTS := MIN(PTS, 5);

    (* this part is only to calculate the polynom parameters, which are then stores in the Y array
    	the array values, it is not needed during runtime, unless the parameters will change during runtime
    	the remaining code without this setup code can be used within a function to calculate specific functions
    	the content of the arrays is then used as constant values within the function *)

    FOR I := 1 TO PTS DO
    	stop := I + 1;
       	FOR J := PTS TO stop BY -1 DO
       		XY[J,1] := (XY[J,1] - XY[J-1,1]) / (XY[J,0] - XY[J-I,0]);
    	END_FOR
    END_FOR


    (* this part is the actual calculation *)
    POLYNOM_INT := 0.0;
    FOR I := PTS TO 1 BY -1 DO
           POLYNOM_INT := POLYNOM_INT * (X - XY[I,0]) + XY[I,1];
    END_FOR


    (* revision history
    hm	8. okt 2007	rev 1.0
    	original version

    hm	17. dec 2007	rev 1.1
    	init makes no sense for a function

    hm	22. feb 2008	rev 1.2
    	improved performance

    hm	10. mar. 2009	rev 1.3
    	changed syntax of real constants to 0.0

    *)

END_FUNCTION
