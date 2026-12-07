(*==============================================================================
 * 组件名称 (Component)  : FB_DL_NetWorldWeatherIconOscat
 * 类型 (Type)           : FB
 * 溯源 (Origin)         : 开源导入 · https://github.com/tkucic/brOscatLib
 *                         上游 oscat ｜ 原 POU WORLD_WEATHER_ICON_OSCAT ｜ License MIT
 * 装配说明 (Assembly)   : 声明(.fun)+实现体(.st)+TYPE(.typ)+常量(.var) 四合一，
 *                         并递归内联所依赖上游 POU（0 个：无）、
 *                         全局常量（0 个）
 *                         → 本件**零跨件引用、可独立编译、可独立交付**
 * 适配范围 (Scope)      : 仅做命名规范化、依赖内联与可移植性改写，算法保持上游原样
 * 版本 (Version)        : 1.2.0 ｜ 轮次 (Round) : IMPORT-v1
 * 免责 (Notice)         : 版权归上游作者，按 MIT 条款使用
 *============================================================================*)
TYPE WORLD_WEATHER_DATA :
STRUCT
        CUR : WORLD_WEATHER_CUR;
        DAY : ARRAY[0..4] OF WORLD_WEATHER_DAY;
    END_STRUCT;
END_TYPE
TYPE WORLD_WEATHER_CUR :
STRUCT
        OBSERVATION_TIME : STRING[8];
        TEMP_C : INT;
        WEATHER_CODE : INT;
        WEATHER_DESC : STRING[60];
        WEATHER_ICON : INT;
        WIND_SPEED_MILES : INT;
        WIND_SPEED_KMPH : INT;
        WIND_DIR_DEGREE : INT;
        WIND_DIR16POINT : STRING[3];
        PRECIPMM : REAL;
        HUMIDITY : INT;
        VISIBILITY : INT;
        PRESSURE : INT;
        CLOUDOVER : INT;
    END_STRUCT;
END_TYPE
TYPE WORLD_WEATHER_DAY :
STRUCT
        DATE_OF_DAY : STRING[10];
        TEMP_MAX_C : INT;
        TEMP_MAX_F : INT;
        TEMP_MIN_C : INT;
        TEMP_MIN_F : INT;
        WIND_SPEED_MILES : INT;
        WIND_SPEED_KMPH : INT;
        WIND_DIR_DEGREE : INT;
        WIND_DIR16POINT : STRING[3];
        WEATHER_CODE : INT;
        WEATHER_DESC : STRING[60];
        WEATHER_ICON : INT;
        PRECIPMM : REAL;
    END_STRUCT;
END_TYPE
// ---------------------------------------------------------------------------
// 参数说明 / Parameter reference（R121-MAINT · 由 VAR_INPUT/VAR_OUTPUT/VAR_IN_OUT 真实声明逐行派生，
// 类型与方向为源码原文，非推测；描述取原声明内联注释，原文无注释者标注「原文无注」）
// [IN   ] ACTIVATE           : BOOL ｜ 原文无注
// [INOUT] WW                 : WORLD_WEATHER_DATA ｜ 原文无注
// 依据 / source: 上游文档 https://github.com/tkucic/brOscatLib（参数语义以该文档为准）
// 注：上游未提供逐参注释，本表按声明顺序给出名称·类型·方向，解释以依据文档为准
// 调用示例 / usage:  FB_DL_NetWorldWeatherIconOscat(ACTIVATE := TRUE, WW := stTmp);
//   输出 WW 于调用后读取（不作实参）；aRef/stTmp/'text' 为占位实参，按现场变量类型替换
// 扫描周期 / scan:  FB 状态存于实例，须在周期任务中每扫描调用一次；启停由实例 EN/使能管理
// 运行环境 / env:  IEC 61131-3 标准 ST；第三方平台（CODESYS / TwinCAT / 汇川）移植见 LIBRARY_MANUAL
// 测试状态 / test:  待执行（本表仅静态派生，未做运行期验证；执行记录须另附）
// ---------------------------------------------------------------------------

FUNCTION_BLOCK FB_DL_NetWorldWeatherIconOscat (* Weather *)(* http://www.oscat.de/images/OSCATNetwork/oscat_netlib121_en.pdf#page=215 *)
    VAR_IN_OUT 
        WW : WORLD_WEATHER_DATA;
    END_VAR
    VAR_INPUT 
        ACTIVATE : BOOL;
    END_VAR
    VAR 
        dat : ARRAY[0..41] OF INT := [0, 14, 12, 9, 9, 0, 7, 7, 0, 2, 2, 3, 3, 1, 0, 0, 17, 4, 4, 3, 3, 1, 0, 0, 17, 2, 2, 3, 3, 1, 0, 0, 17, 2, 4, 3, 3, 1, 0, 0, 17, 0];
        act_last : BOOL;
        x : INT;
        i : INT;
    END_VAR
    (*http://www.oscat.de/images/OSCATNetwork/oscat_netlib121_en.pdf#page=215*)
    IF ACTIVATE AND act_last = FALSE THEN
    	x := LIMIT(0,WW.CUR.WEATHER_ICON,41);
    	WW.CUR.WEATHER_ICON := dat[x];
    	FOR i := 0 TO 4 DO
    		x := LIMIT(0,WW.DAY[i].WEATHER_ICON,41);
    		WW.DAY[i].WEATHER_ICON := dat[x];
    	END_FOR
    END_IF
    act_last := ACTIVATE;

    (* revision history
    ks	04. may. 2011	rev 1.0
    	original version
    *)
END_FUNCTION_BLOCK
