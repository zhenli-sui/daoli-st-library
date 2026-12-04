(*==============================================================================
 * 组件名称 (Component)  : FC_DL_J1939FmiSeverityClass
 * 类型 (Type)           : FC（纯函数）
 * 目录 (Category)       : DL_MathData ｜ 桶 B4 通信协议·J1939 故障模式
 * 功能 (Function)       :
 *   把 FMI（0..31 故障模式标识）映射为严重度等级与建议动作，并给出故障性质
 *   分类（电气 / 机械 / 数据 / 性能）。DM1 只给 SPN+FMI，不给严重度；把 FMI
 *   直接当严重度用会让"开路"和"数据漂移"同级报警，运维无法排序。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据 SAE J1939-73 附录 A
 *                         （FMI 0..31 定义）与第 5.7 节 DM1 处理建议
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 / S7-1500；纯整数
 * 接口约定 (Contract)   : nSeverity 1=停机 2=降额 3=尽快检修 4=监视；
 *                         未定义 FMI 一律 4 级并置 bUnknown
 * 轮次 (Round)          : AUTHOR-R138 ｜ 版本 (Version) : 1.0.0
 *=============================================================================*)
// 参数说明 / Parameter reference
//   nFmi : 0..31；本表按 J1939-73 附录 A 归类
//   nAction : 1 立即停机 / 2 降额运行 / 3 尽快检修 / 4 继续监视 /
//             5 查线束 / 6 重新标定
// 计算口径 / formula: 查表，无算术
// 调用示例 / usage:
//   bOk := FC_DL_J1939FmiSeverityClass(nFmi := 5, nSeverity => nSev,
//           nAction => nAct, bElectrical => bElec);
//   // FMI 5（电流低于正常/开路）-> 3 级、动作 5 查线束、电气类
// 扫描周期 / 每解出一个 DTC 调用一次
// 运行环境 / env: IEC 61131-3 标准 ST；零 GVL、零物理地址
// 测试状态 / test: 待执行（仅过静态编译闸）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_J1939FmiSeverityClass : BOOL
VAR_INPUT
    nFmi : INT;   // 故障模式标识 [0..31]
END_VAR
VAR_OUTPUT
    nSeverity   : INT;    // 1..4
    nAction     : INT;    // 1..6
    bElectrical : BOOL;   // 电气类（电压/电流/开路/对地）
    bMechanical : BOOL;   // 机械类（不响应/频率/卡滞）
    bData       : BOOL;   // 数据类（越界/跳变/通信）
    bPerformance: BOOL;   // 性能类（达不到目标）
    bUnknown    : BOOL;   // 保留或未定义
END_VAR

// 段 1｜预置
nSeverity := 4;
nAction := 4;
bElectrical := FALSE;
bMechanical := FALSE;
bData := FALSE;
bPerformance := FALSE;
bUnknown := FALSE;

// 段 2｜范围守卫
IF (nFmi < 0) OR (nFmi > 31) THEN
    bUnknown := TRUE;
    FC_DL_J1939FmiSeverityClass := FALSE;
    RETURN;
END_IF;

// 段 3｜分类表
CASE nFmi OF
    0:    // 数据有效但高于正常范围（最严重）
        nSeverity := 2; nAction := 2; bData := TRUE;
    1:    // 数据有效但低于正常范围（最严重）
        nSeverity := 2; nAction := 2; bData := TRUE;
    2:    // 数据间歇/跳动/不正确
        nSeverity := 3; nAction := 3; bData := TRUE;
    3:    // 电压高于正常 / 对高短路
        nSeverity := 3; nAction := 5; bElectrical := TRUE;
    4:    // 电压低于正常 / 对低短路
        nSeverity := 3; nAction := 5; bElectrical := TRUE;
    5:    // 电流低于正常 / 开路
        nSeverity := 3; nAction := 5; bElectrical := TRUE;
    6:    // 电流高于正常 / 对地短路
        nSeverity := 1; nAction := 1; bElectrical := TRUE;
    7:    // 机械系统不响应
        nSeverity := 1; nAction := 1; bMechanical := TRUE;
    8:    // 频率/脉宽/周期异常
        nSeverity := 3; nAction := 3; bMechanical := TRUE;
    9:    // 更新速率异常
        nSeverity := 3; nAction := 3; bData := TRUE;
    10:   // 变化率异常
        nSeverity := 3; nAction := 3; bData := TRUE;
    11:   // 根因未知
        nSeverity := 3; nAction := 3;
    12:   // 智能设备/存储器故障
        nSeverity := 1; nAction := 1; bElectrical := TRUE;
    13:   // 未标定
        nSeverity := 3; nAction := 6; bData := TRUE;
    14:   // 特殊说明
        nSeverity := 4; nAction := 4;
    15:   // 高于正常范围（最轻）
        nSeverity := 4; nAction := 4; bPerformance := TRUE;
    16:   // 高于正常范围（中等）
        nSeverity := 3; nAction := 3; bPerformance := TRUE;
    17:   // 低于正常范围（最轻）
        nSeverity := 4; nAction := 4; bPerformance := TRUE;
    18:   // 低于正常范围（中等）
        nSeverity := 3; nAction := 3; bPerformance := TRUE;
    19:   // 收到的网络数据错误
        nSeverity := 3; nAction := 3; bData := TRUE;
    31:   // 条件存在
        nSeverity := 2; nAction := 2;
ELSE
    nSeverity := 4; nAction := 4; bUnknown := TRUE;
END_CASE;

FC_DL_J1939FmiSeverityClass := TRUE;
END_FUNCTION
