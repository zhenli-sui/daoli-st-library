(*==============================================================================
 * 组件名称 (Component)  : FB_DL_NetIrtransRcv8
 * 所属子库 (Sublibrary) : DL_Base ｜ 类型 (Type) : FB
 * 溯源 (Origin)         : 开源导入 · https://github.com/tkucic/brOscatLib ｜ 上游 oscatNetw.IRTRANS_RCV_8 ｜ 原 POU IRTRANS_RCV_8 ｜ commit brOscatLib-m ｜ License MIT
 *                        适配说明：声明（.fun）+ 实现体（.st）+ 所需 TYPE（.typ）三合一装配，
 *                        仅做命名规范化，算法实现保持上游原样（可审计、可回溯）
 * 版本 (Version)        : 1.0.0 ｜ 轮次 (Round) : IMPORT-v1
 * 免责 (Notice)         : 版权归上游作者，按 MIT 条款使用
 *============================================================================*)
// ---------------------------------------------------------------------------
// 参数说明 / Parameter reference（R121-MAINT · 由 VAR_INPUT/VAR_OUTPUT/VAR_IN_OUT 真实声明逐行派生，
// 类型与方向为源码原文，非推测；描述取原声明内联注释，原文无注释者标注「原文无注」）
// [IN   ] DEV_CODE           : STRING[255] ｜ 原文无注
// [IN   ] KEY_CODE_0         : STRING[255] ｜ 原文无注
// [IN   ] KEY_CODE_1         : STRING[255] ｜ 原文无注
// [IN   ] KEY_CODE_2         : STRING[255] ｜ 原文无注
// [IN   ] KEY_CODE_3         : STRING[255] ｜ 原文无注
// [IN   ] KEY_CODE_4         : STRING[255] ｜ 原文无注
// [IN   ] KEY_CODE_5         : STRING[255] ｜ 原文无注
// [IN   ] KEY_CODE_6         : STRING[255] ｜ 原文无注
// [IN   ] KEY_CODE_7         : STRING[255] ｜ 原文无注
// [IN   ] CMD                : BOOL ｜ 原文无注
// [INOUT] DEV                : STRING[255] ｜ 原文无注
// [INOUT] KEY                : STRING[255] ｜ 原文无注
// [OUT  ] Q0                 : BOOL ｜ 原文无注
// [OUT  ] Q1                 : BOOL ｜ 原文无注
// [OUT  ] Q2                 : BOOL ｜ 原文无注
// [OUT  ] Q3                 : BOOL ｜ 原文无注
// [OUT  ] Q4                 : BOOL ｜ 原文无注
// [OUT  ] Q5                 : BOOL ｜ 原文无注
// [OUT  ] Q6                 : BOOL ｜ 原文无注
// [OUT  ] Q7                 : BOOL ｜ 原文无注
// 依据 / source: 上游文档 https://github.com/tkucic/brOscatLib（参数语义以该文档为准）
// 注：上游未提供逐参注释，本表按声明顺序给出名称·类型·方向，解释以依据文档为准
// 调用示例 / usage:  FB_DL_NetIrtransRcv8(DEV_CODE := 'text', KEY_CODE_0 := 'text', KEY_CODE_1 := 'text', KEY_CODE_2 := 'text', KEY_CODE_3 := 'text', KEY_CODE_4 := 'text');
//   输出 Q0、Q1、Q2、Q3、Q4、Q5、Q6、Q7 于调用后读取（不作实参）；aRef/stTmp/'text' 为占位实参，按现场变量类型替换
// 扫描周期 / scan:  FB 状态存于实例，须在周期任务中每扫描调用一次；启停由实例 EN/使能管理
// 运行环境 / env:  IEC 61131-3 标准 ST；第三方平台（CODESYS / TwinCAT / 汇川）移植见 LIBRARY_MANUAL
// 测试状态 / test:  待执行（本表仅静态派生，未做运行期验证；执行记录须另附）
// ---------------------------------------------------------------------------
FUNCTION_BLOCK FB_DL_NetIrtransRcv8 (* Driver *)(* http://www.oscat.de/images/OSCATNetwork/oscat_netlib121_en.pdf#page=39 *)
    VAR_INPUT 
        DEV_CODE : STRING[255];
        KEY_CODE_0 : STRING[255];
        KEY_CODE_1 : STRING[255];
        KEY_CODE_2 : STRING[255];
        KEY_CODE_3 : STRING[255];
        KEY_CODE_4 : STRING[255];
        KEY_CODE_5 : STRING[255];
        KEY_CODE_6 : STRING[255];
        KEY_CODE_7 : STRING[255];
        CMD : BOOL;
    END_VAR
    VAR_IN_OUT 
        DEV : STRING[255];
        KEY : STRING[255];
    END_VAR
    VAR_OUTPUT 
        Q0 : BOOL;
        Q1 : BOOL;
        Q2 : BOOL;
        Q3 : BOOL;
        Q4 : BOOL;
        Q5 : BOOL;
        Q6 : BOOL;
        Q7 : BOOL;
    END_VAR
    VAR 
        decode : BOOL;
    END_VAR
    (*http://www.oscat.de/images/OSCATNetwork/oscat_netlib121_en.pdf#page=39*)
    decode := CMD AND DEV_CODE = DEV;

    Q0 := KEY = KEY_CODE_0 AND decode;
    Q1 := KEY = KEY_CODE_1 AND decode;
    Q2 := KEY = KEY_CODE_2 AND decode;
    Q3 := KEY = KEY_CODE_3 AND decode;
    Q4 := KEY = KEY_CODE_4 AND decode;
    Q5 := KEY = KEY_CODE_5 AND decode;
    Q6 := KEY = KEY_CODE_6 AND decode;
    Q7 := KEY = KEY_CODE_7 AND decode;


    (* revision history
    hm	2. jan 2008		rev 1.0
    	original version

    hm	17. oct 2008	rev 1.1
    	improved performance

    hm	19. oct. 2008	rev 1.2
    	changed input device_code to DEV_CODE and device to DEV for compatibility reasons

    hm	06. dec. 2008	rev 1.3
    	IRTRANS_1 renamed to FB_DL_NetIrtransRcv8

    *)
END_FUNCTION_BLOCK
