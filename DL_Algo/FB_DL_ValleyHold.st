(*==============================================================================
 * 组件名称 (Component)  : FB_DL_ValleyHold
 * 类型 (Type)           : FB（谷值保持器）
 * 溯源 (Origin)         : 原创实现 · clean-room · 参考公开算法描述：minimum-hold with reset（过程极值保持惯例）
 *                         未复制任何源码行；origin.mode = original-cport ｜ license = MIT
 * 适配范围 (Scope)      : 最低液位/最低压力/最小电流捕捉，批次内极值保持
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 InoProShop 均直接可用
 *                         （仅用 IEC 61131-3 标准算子与标准函数，无平台专有构造）
 * 接口语义 (Interface)  : fIn 输入；bReset 复位；fHeld 保持最小值；nUpdates 刷新次数；bNewMin 本扫刷新；bValid
 * 设计约束 (Design)     : ① 首扫以输入初始化（不假设 0）；② 复位后立即以当拍输入重装；③ 无死区，纯极值语义
 * 版本 (Version)        : 1.0.0 ｜ 轮次 (Round) : C-PORT-R119
 * 免责 (Notice)         : MIT 发布
 *============================================================================*)
// ---------------------------------------------------------------------------
// 参数说明 / Parameter reference（R121-MAINT · 由 VAR_INPUT/VAR_OUTPUT/VAR_IN_OUT 真实声明逐行派生，
// 类型与方向为源码原文，非推测；描述取原声明内联注释，原文无注释者标注「原文无注」）
// [IN   ] fIn                : REAL ｜ 原文无注
// [IN   ] bReset             : BOOL := FALSE ｜ 原文无注
// [OUT  ] fHeld              : REAL ｜ 原文无注
// [OUT  ] nUpdates           : INT ｜ 原文无注
// [OUT  ] bNewMin            : BOOL ｜ 原文无注
// [OUT  ] bValid             : BOOL ｜ 原文无注
// 注：上游未提供逐参注释，本表按声明顺序给出名称·类型·方向，解释以依据文档为准
// 调用示例 / usage:  FB_DL_ValleyHold(fIn := 1.0, bReset := TRUE);
//   输出 fHeld、nUpdates、bNewMin、bValid 于调用后读取（不作实参）
// 扫描周期 / scan:  FB 状态存于实例，须在周期任务中每扫描调用一次；启停由实例 EN/使能管理
// 运行环境 / env:  IEC 61131-3 标准 ST；第三方平台（CODESYS / TwinCAT / 汇川）移植见 LIBRARY_MANUAL
// 测试状态 / test:  待执行（本表仅静态派生，未做运行期验证；执行记录须另附）
// ---------------------------------------------------------------------------
FUNCTION_BLOCK FB_DL_ValleyHold
VAR_INPUT
    fIn    : REAL;
    bReset : BOOL := FALSE;
END_VAR
VAR_OUTPUT
    fHeld   : REAL;
    nUpdates : INT;
    bNewMin : BOOL;
    bValid  : BOOL;
END_VAR
VAR
    bInit : BOOL;
END_VAR
bNewMin := FALSE;
bValid := TRUE;
IF bReset OR (NOT bInit) THEN
    fHeld := fIn;
    nUpdates := 0;
    bInit := TRUE;
ELSIF fIn < fHeld THEN
    fHeld := fIn;
    nUpdates := nUpdates + 1;
    bNewMin := TRUE;
END_IF
END_FUNCTION_BLOCK
