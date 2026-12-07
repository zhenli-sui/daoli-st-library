(*==============================================================================
 * 组件名称 (Component)  : FB_DL_NetWorldWeatherDescGe
 * 类型 (Type)           : FB
 * 溯源 (Origin)         : 开源导入 · https://github.com/tkucic/brOscatLib
 *                         上游 oscat ｜ 原 POU WORLD_WEATHER_DESC_GE ｜ License MIT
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
// 调用示例 / usage:  FB_DL_NetWorldWeatherDescGe(ACTIVATE := TRUE, WW := stTmp);
//   输出 WW 于调用后读取（不作实参）；aRef/stTmp/'text' 为占位实参，按现场变量类型替换
// 扫描周期 / scan:  FB 状态存于实例，须在周期任务中每扫描调用一次；启停由实例 EN/使能管理
// 运行环境 / env:  IEC 61131-3 标准 ST；第三方平台（CODESYS / TwinCAT / 汇川）移植见 LIBRARY_MANUAL
// 测试状态 / test:  待执行（本表仅静态派生，未做运行期验证；执行记录须另附）
// ---------------------------------------------------------------------------

FUNCTION_BLOCK FB_DL_NetWorldWeatherDescGe (* Weather *)(* http://www.oscat.de/images/OSCATBasic/oscat_basic333_en.pdf#page=210 *)
    VAR_IN_OUT 
        WW : WORLD_WEATHER_DATA;
    END_VAR
    VAR_INPUT 
        ACTIVATE : BOOL;
    END_VAR
    VAR 
        act_last : BOOL;
        x : INT;
        y : INT;
        str : STRING[60];
        i : INT;
    END_VAR
    (*http://www.oscat.de/images/OSCATBasic/oscat_basic333_en.pdf#page=210*)
    IF ACTIVATE AND act_last = FALSE THEN
    	i := 0;
    	FOR y := 1 TO 12 DO
    		CASE y OF
    		1,3,5,7,9:		x :=  WW.DAY[i].WEATHER_CODE;
    		2,4,6,8,10:	WW.DAY[i].WEATHER_DESC := str;
    					i := i + 1;
    		11:			x :=  WW.CUR.WEATHER_CODE;
    		12:			WW.CUR.WEATHER_DESC := str;
    		END_CASE

    		CASE x OF
    			113	:	str := 'heiter/sonnig';
    			116	:	str := 'stellenweise wolkig';
    			119	:	str := 'wolkig';
    			122	:	str := 'bewölkt';
    			143	:	str := 'Nebel';
    			176	:	str := 'stellenweise nahegelegener Regen';
    			179	:	str := 'stellenweise nahegelegener Schneefall';
    			182	:	str := 'stellenweise nahegelegener Eisregen';
    			185	:	str := 'stellenweise gefrierender Niesel';
    			200	:	str := 'nahegelegene Sturm';
    			227	:	str := 'Schneetreiben';
    			230	:	str := 'Schneesturm';
    			248	:	str := 'Nebel';
    			260	:	str := 'gefrierender Nebel';
    			263	:	str := 'stellenweise leichter Nieselregen';
    			266	:	str := 'leichter Niesel';
    			281	:	str := 'gefrierender Nieselregen';
    			284	:	str := 'stark gefrierender Nieselregen';
    			293	:	str := 'stellenweise leichter Regen';
    			296	:	str := 'leichter Regen';
    			299	:	str := 'zeitweise etwas Regen';
    			302	:	str := 'mäßiger Regen';
    			305	:	str := 'zeitweise etwas starker Regen';
    			308	:	str := 'starker Regen';
    			311	:	str := 'leichter gefrierender Regen';
    			314	:	str := 'mäßiger oder starker Eisregen';
    			317	:	str := 'leichter Eisregen';
    			320	:	str := 'mäßiger oder starker Eisregen';
    			323	:	str := 'stellenweise leichter Schneefall';
    			326	:	str := 'leichter Scheefall';
    			329	:	str := 'stellenweise moderater Schneefall';
    			332	:	str := 'mäßiger Schnee';
    			335	:	str := 'stellenweise starker Scheefall';
    			338	:	str := 'starker Schneefall';
    			350	:	str := 'Hagel';
    			353	:	str := 'leichte Regenfälle';
    			356	:	str := 'mäßiger oder starker Regenfall';
    			359	:	str := 'sintflutartige Regenfälle';
    			362	:	str := 'leichter Eisregen';
    			365	:	str := 'mäßiger oder starker Eisregen';
    			368	:	str := 'leichte Schneeschauer';
    			371	:	str := 'mäßiger oder starker Schneefall';
    			374	:	str := 'leichter Hagel';
    			377	:	str := 'mäßiger oder starker Hagel';
    			386	:	str := 'stellenweise leichter Regen in Gewittergebiet';
    			389	:	str := 'mäßiger oder starker Regen in Gewittergebiet';
    			392	:	str := 'stellenweise leichter Schneefall in Gewittergebiet';
    			395	:	str := 'mäßiger oder starker Schnee in Gewittergebiet';
    		ELSE
    			str := 	'nicht verfügbar';
    		END_CASE
    	END_FOR
    END_IF
    act_last := ACTIVATE;

    (* revision history
    ks	04. may. 2011	rev 1.0
    	original version
    *)
END_FUNCTION_BLOCK
