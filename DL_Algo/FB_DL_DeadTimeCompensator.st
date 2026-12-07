(*==============================================================================
 * 组件名称 (Component)  : FB_DL_DeadTimeCompensator
 * 类型 (Type)           : FB（含状态）
 * 目录 (Category)       : DL_Algo
 * 功能 (Function)       : 纯滞后补偿器的延迟环节：把设定值/指令按 nTaps 拍延后输出，
 *                         供 Smith 预估器、前馈通道对齐使用（大滞后对象的标准配套）
 * 溯源 (Origin)         : 原创实现（clean-room）
 * 参考 (Reference)      : 公开算法 discrete dead-time (transport delay) buffer，即
 *                         环形/移位寄存器延迟线（数字控制标准做法）
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS / TwinCAT / 汇川 —— 定长数组 + 升序回填，本编译器
 *                         不支持 DOWNTO 故用 n-1-k 反向索引
 * 接口约定 (Contract)   : nTaps 钳位 1..255；1 拍即直通；每扫描周期调用一次，采样率
 *                         变化时须同时改 nTaps 以保持等效延时
 * 轮次 (Round)          : C-PORT-R120 ｜ 版本 (Version) : 1.0.0
 *============================================================================*)
// ---------------------------------------------------------------------------
// 参数说明 / Parameter reference（R121-MAINT · 由 VAR_INPUT/VAR_OUTPUT/VAR_IN_OUT 真实声明逐行派生，
// 类型与方向为源码原文，非推测；描述取原声明内联注释，原文无注释者标注「原文无注」）
// 功能 / function: 纯滞后补偿器的延迟环节：把设定值/指令按 nTaps 拍延后输出，
// [IN   ] bReset             : BOOL ｜ 原文无注
// [IN   ] fIn                : LREAL ｜ 原文无注
// [OUT  ] fOut               : LREAL ｜ 原文无注
// 注：上游未提供逐参注释，本表按声明顺序给出名称·类型·方向，解释以依据文档为准
// 调用示例 / usage:  FB_DL_DeadTimeCompensator(bReset := TRUE, fIn := 1.0);
//   输出 fOut 于调用后读取（不作实参）
// 扫描周期 / scan:  FB 状态存于实例，须在周期任务中每扫描调用一次；启停由实例 EN/使能管理
// 运行环境 / env:  IEC 61131-3 标准 ST；第三方平台（CODESYS / TwinCAT / 汇川）移植见 LIBRARY_MANUAL
// 测试状态 / test:  待执行（本表仅静态派生，未做运行期验证；执行记录须另附）
// ---------------------------------------------------------------------------
FUNCTION_BLOCK FB_DL_DeadTimeCompensator
VAR_INPUT
    bReset : BOOL;
    fIn    : LREAL;
    nTaps  : INT;         (* 延迟拍数 1..255 *)
END_VAR
VAR_OUTPUT
    fOut   : LREAL;
    nActive: INT;         (* 实际生效拍数（钳位后） *)
END_VAR
VAR
    pBuf : ARRAY[0..255] OF LREAL;
    k    : INT;
    i    : INT;
    n    : INT;
END_VAR

IF bReset THEN
    FOR k := 0 TO 255 DO
        pBuf[k] := 0.0;
    END_FOR;
    fOut := 0.0;
    nActive := 1;
    RETURN;
END_IF;

n := nTaps;
IF n < 1 THEN
    n := 1;
ELSIF n > 256 THEN
    n := 256;
END_IF;
nActive := n;

(* 升序 + 反向索引回填：pBuf[0] 为最新 *)
FOR k := 0 TO n - 2 DO
    i := n - 1 - k;
    pBuf[i] := pBuf[i - 1];
END_FOR;
pBuf[0] := fIn;
fOut := pBuf[n - 1];
END_FUNCTION_BLOCK
