(*==============================================================================
 * 组件名称 (Component)  : FC_DL_AutoTorqueAngleWindow
 * 类型 (Type)           : FC（纯函数）
 * 目录 (Category)       : DL_Process ｜ 桶 B7 行业应用·汽车·总装拧紧
 * 功能 (Function)       :
 *   拧紧扭矩-转角窗口判定：先判扭矩带，再判转角带，四类结果分开编码。
 *   顺序不能反：转角是扭矩达到贴合点之后的增量，扭矩本身不合格时转角没有解释意义，
 *   所以先判扭矩（低扭/过扭），扭矩合格后才用转角区分贴合不良与滑牙。
 *   滑牙（螺纹被拉脱）的特征是转角远超上限而扭矩上不去，
 *   贴合不良（间隙未压紧）的特征是转角明显偏小，两者处置完全不同。
 *   输出弹性斜率供趋势分析：同一工位斜率连续下降通常是螺纹或支撑面异常的前兆。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据GB/T 19804（焊接结构一般尺寸公差）、ISO 14373（点焊工艺评定）、AWS D8.9M（电阻点焊质量检验）、GB/T 9286（漆膜附着力）、ISO 12944（防腐涂装）、GB 24409（车辆涂料 VOC）、GB/T 16823（螺纹紧固件拧紧）、VDA 6.3（过程审核）、IATF 16949；GB/T 16823.2（紧固件扭矩-夹紧力）、ISO 16047（紧固试验）、VDI 2230（螺栓连接设计）、IATF 16949 第 8.5.1 节
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 AM / S7-1500；仅 REAL/BOOL/INT
 * 接口约定 (Contract)   : 纯函数；窗口参数非正或上下限倒置返回 FALSE；nResult 0~4 见输出说明
 * 轮次 (Round)          : AUTHOR-R148 ｜ 版本 (Version) : 1.0.0
 *=============================================================================*)
// 参数说明 / Parameter reference
// [IN  ] fTorque_Nm    : REAL                     ｜ 终拧扭矩 N·m
// [IN  ] fAngle_deg    : REAL                     ｜ 贴合点后转角 °
// [IN  ] fTqMin        : REAL                     ｜ 扭矩下限 N·m
// [IN  ] fTqMax        : REAL                     ｜ 扭矩上限 N·m
// [IN  ] fAngMin       : REAL                     ｜ 转角下限 °
// [IN  ] fAngMax       : REAL                     ｜ 转角上限 °
// [OUT ] nResult       : INT                      ｜ 0 合格/1 低扭/2 过扭/3 转角偏小/4 转角偏大
// [OUT ] fSlope        : REAL                     ｜ 弹性斜率 N·m/°（扭矩增量/转角）
// [OUT ] bOk           : BOOL                     ｜ nResult = 0
// 计算口径 / formula: slope = (T−T_snug)/θ，此处以 T/θ 近似；先判扭矩带再判转角带
// 调用示例 / usage:
//   bOk := FC_DL_AutoTorqueAngleWindow(fTorque_Nm := 45.2, fAngle_deg := 92.0,
//            fTqMin := 40.0, fTqMax := 50.0, fAngMin := 60.0, fAngMax := 120.0,
//            nResult => nR, fSlope => fS, bOk => bPass);
//   // 45.2 在 40~50、92 在 60~120 → nResult = 0；斜率 0.49 N·m/°
//   // 若扭矩 45.2 但转角 35° → nResult = 3（贴合不良，查支撑面毛刺/涂胶厚度）
// 扫描周期 / scan:  每颗螺栓拧紧完成后调用一次（事件驱动）；纯函数无状态
// 运行环境 / env:   IEC 61131-3 标准 ST；零 GVL、零物理地址；平台无关
// 测试状态 / test:  待执行（仅过静态编译闸）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_AutoTorqueAngleWindow : BOOL
VAR_INPUT
    fTorque_Nm     : REAL;
    fAngle_deg     : REAL;
    fTqMin         : REAL;
    fTqMax         : REAL;
    fAngMin        : REAL;
    fAngMax        : REAL;
END_VAR
VAR_OUTPUT
    nResult        : INT;
    fSlope         : REAL;
    bOk            : BOOL;
END_VAR
VAR
    fS             : REAL;
END_VAR
FC_DL_AutoTorqueAngleWindow := FALSE;
nResult := -1; fSlope := 0.0; bOk := FALSE;

// 段 1｜输入域
IF (fTqMin <= 0.0) OR (fTqMax <= fTqMin) THEN
    RETURN;
END_IF;
IF (fAngMin <= 0.0) OR (fAngMax <= fAngMin) THEN
    RETURN;
END_IF;
IF (fTorque_Nm < 0.0) OR (fAngle_deg < 0.0) THEN
    RETURN;
END_IF;

// 段 2｜先判扭矩带：转角在扭矩不合格时无解释意义
IF fTorque_Nm < fTqMin THEN
    nResult := 1;
ELSIF fTorque_Nm > fTqMax THEN
    nResult := 2;
ELSE
    // 段 3｜扭矩合格后再判转角：偏小=贴合不良，偏大=滑牙
    IF fAngle_deg < fAngMin THEN
        nResult := 3;
    ELSIF fAngle_deg > fAngMax THEN
        nResult := 4;
    ELSE
        nResult := 0;
    END_IF;
END_IF;

// 段 4｜弹性斜率（趋势用，转角为 0 时置 0 防除零）
IF fAngle_deg > 0.5 THEN
    fS := fTorque_Nm / fAngle_deg;
    fSlope := fS;
END_IF;
IF nResult = 0 THEN
    bOk := TRUE;
END_IF;
FC_DL_AutoTorqueAngleWindow := TRUE;
END_FUNCTION
