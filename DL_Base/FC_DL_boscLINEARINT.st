(*==============================================================================
 * 组件名称 (Component)  : FC_DL_boscLINEARINT
 * 类型 (Type)           : FC
 * 溯源 (Origin)         : 开源导入 · https://github.com/tkucic/brOscatLib ｜ 原 POU LINEAR_INT ｜ License MIT
 *                         来源文件：oscatBasic/LINEAR_INT.st
 * 装配说明 (Assembly)   : 声明段 + 实现体 + 所需 DUT(0) 合并为单文件
 * 适配范围 (Scope)      : 仅做命名规范化与 DUT 内联；剔除 TwinCAT 专有构造
 * 版本 (Version)        : 1.0.0 ｜ 轮次 (Round) : IMPORT-bosc
 * 免责 (Notice)         : 版权归上游作者，按 MIT 条款使用
 *============================================================================*)
FUNCTION LINEAR_INT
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
    LINEAR_INT := ((XY[i,1] - XY[i-1,1]) * X - XY[i,1] * XY[i-1,0] + XY[i-1,1] * XY[i,0]) / (XY[i,0] - XY[i-1,0]);

    (* revision history
    hm	7. oct 2007		rev 1.0
    	original version

    hm	27 dec 2007		rev 1.1
    	changed code for better performance
    *)

END_FUNCTION
