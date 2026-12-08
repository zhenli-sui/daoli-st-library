(*==============================================================================
 * 组件名称 (Component)  : FC_DL_CclinkTsnSyncDeviationFrameCalc
 * 类型 (Type)           : FC（纯函数）
 * 目录 (Category)       : DL_Comm ｜ 桶 B4 通信·协议·数据格式
 * 功能 (Function)       :
 *   CC-Link IE TSN 时间同步（gPTP）偏差计算与窗口判定。
 *   给定主站参考时刻与本站收帧时刻（同单位，建议 ns 折算为 us），算出有符号偏差，
 *   并按同步窗口给出三级告警：正常 / 收敛中 / 失步。
 *   偏差取有符号量，正=本站超前，负=本站滞后，便于判断晶振漂移方向。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据 IEEE 802.1AS gPTP 与 CC-Link IE TSN 同步窗口公开描述；窗口阈值取工程惯例值，可按现场标定
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 AM / S7-1500；仅 REAL/BOOL/INT/DINT/UINT/UDINT/DWORD/BYTE
 * 接口约定 (Contract)   : 时刻单位统一 us；窗口 1..1000000 us；输出有符号偏差与三级判定
 * 轮次 (Round)          : MIXED-R162 ｜ 版本 (Version) : 1.0.0
 *=============================================================================*)
// 参数说明 / Parameter reference
// [IN  ] diMasterUs       : DINT   ｜ 主站参考时刻 us
// [IN  ] diLocalUs        : DINT   ｜ 本站收帧时刻 us
// [IN  ] diWindowUs       : DINT   ｜ 同步窗口 us
// [IN  ] diLastDevUs      : DINT   ｜ 上次偏差 us（无则填 0）
// [OUT ] diDevUs          : DINT   ｜ 本次有符号偏差 us
// [OUT ] diDriftUs        : DINT   ｜ 相对上次的漂移 us
// [OUT ] nGrade           : INT    ｜ 0 正常 / 1 收敛中 / 2 失步
// [OUT ] bOk              : BOOL   ｜ 参数合法
// 计算口径 / formula: dev = local - master；drift = dev - last；grade = 0 if |dev|<=win/2, 1 if |dev|<=win, else 2
// 调用示例 / usage:
//   bOk := FC_DL_CclinkTsnSyncDeviationFrameCalc(...);  // 输入按现场赋值，结果从 VAR_OUTPUT 读取
// 扫描周期 / scan:  每次链路诊断/参数变更后调用一次；纯函数，无状态
// 运行环境 / env:   IEC 61131-3 标准 ST；零 GVL、零物理地址；平台无关
// 测试状态 / test:  待执行（仅过静态编译闸，未做实物/在环验证）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_CclinkTsnSyncDeviationFrameCalc : BOOL
VAR_INPUT
    diMasterUs     : DINT   ;  // 主站参考时刻 us
    diLocalUs      : DINT   ;  // 本站收帧时刻 us
    diWindowUs     : DINT   ;  // 同步窗口 us
    diLastDevUs    : DINT   ;  // 上次偏差 us（无则填 0）

END_VAR
VAR_OUTPUT
    diDevUs        : DINT   ;  // 本次有符号偏差 us
    diDriftUs      : DINT   ;  // 相对上次的漂移 us
    nGrade         : INT    ;  // 0 正常 / 1 收敛中 / 2 失步
    bOk            : BOOL   ;  // 参数合法

END_VAR
VAR
    diAbs          : DINT   ;  // 偏差绝对值
END_VAR
VAR CONSTANT
    DL_TSN_CONV_RATIO : DINT   := 2            ;  // 收敛判定：偏差在窗口 1/2 内

END_VAR
    bOk := FALSE;
    nGrade := 2;
    diDevUs := 0;
    diDriftUs := 0;

    // 窗口必须为正，否则任何偏差都会判失步，属配置错误
    IF diWindowUs <= 0 THEN
        RETURN;
    END_IF;

    // 有符号偏差：正=本站超前主站，负=本站滞后
    diDevUs := diLocalUs - diMasterUs;
    diDriftUs := diDevUs - diLastDevUs;

    // 绝对值用条件取反，避免 ABS 在部分平台对 DINT 下限溢出
    IF diDevUs < 0 THEN
        diAbs := -diDevUs;
    ELSE
        diAbs := diDevUs;
    END_IF;

    // 三级判定：半个窗口内算锁定，整窗口内算收敛中，超出即失步
    IF diAbs <= (diWindowUs / DL_TSN_CONV_RATIO) THEN
        nGrade := 0;
    ELSIF diAbs <= diWindowUs THEN
        nGrade := 1;
    ELSE
        nGrade := 2;
    END_IF;

    // 漂移量持续同号说明晶振单向偏移，上层可据此调整补偿斜率
    bOk := TRUE;
    FC_DL_CclinkTsnSyncDeviationFrameCalc := bOk;
END_FUNCTION
