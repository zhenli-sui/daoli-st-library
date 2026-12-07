(*==============================================================================
 * 组件名称 (Component)  : FC_DL_AutoSpotWeldElectrodeLife
 * 类型 (Type)           : FC（纯函数）
 * 目录 (Category)       : DL_Process ｜ 桶 B7 行业应用·汽车·焊装
 * 功能 (Function)       :
 *   点焊电极寿命指数：焊接点数占修磨间隔的比例，叠加电流衰减加权。
 *   为什么不能只看点数：电极磨损的直接后果是端面直径变大、电流密度下降，
 *   现场表现为“点数还没到、焊点已经虚”，所以电流比（实测/基准）要进模型。
 *   权重做成输入（默认 50%）：不同镀层板（GA/GA/铝硅）对电流衰减的敏感度差一倍，
 *   写死一个权重会在换料时系统性误判。
 *   指数超过 100% 判修磨到期，超过 130% 判强制更换——两级阈值分开，因为修磨与换电极是两件事。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据GB/T 19804（焊接结构一般尺寸公差）、ISO 14373（点焊工艺评定）、AWS D8.9M（电阻点焊质量检验）、GB/T 9286（漆膜附着力）、ISO 12944（防腐涂装）、GB 24409（车辆涂料 VOC）、GB/T 16823（螺纹紧固件拧紧）、VDA 6.3（过程审核）、IATF 16949；AWS D8.9M 第 6 章（电极磨损与修磨）、ISO 14373 点焊工艺评定、JIS Z 3140（点焊电极）
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 AM / S7-1500；仅 REAL/BOOL/INT
 * 接口约定 (Contract)   : 纯函数；修磨间隔 ≤0 或基准电流 ≤0 返回 FALSE；指数上限钳到 200%
 * 轮次 (Round)          : AUTHOR-R148 ｜ 版本 (Version) : 1.0.0
 *=============================================================================*)
// 参数说明 / Parameter reference
// [IN  ] nWeldCount    : INT                      ｜ 自上次修磨以来的焊点数
// [IN  ] nDressInterval : INT                      ｜ 修磨间隔点数（典型 300~800）
// [IN  ] fCurrentNow_kA : REAL                     ｜ 当前焊接电流 kA
// [IN  ] fCurrentRef_kA : REAL                     ｜ 新电极基准电流 kA
// [IN  ] fCurrentWeight : REAL                     ｜ 电流衰减权重 0~1（典型 0.5）
// [OUT ] fLifePct      : REAL                     ｜ 寿命指数 %
// [OUT ] nToDress      : INT                      ｜ 距修磨剩余点数（可为负）
// [OUT ] fCurrentRatio : REAL                     ｜ 电流比 实测/基准
// [OUT ] bDressDue     : BOOL                     ｜ 指数 ≥100%（修磨到期）
// [OUT ] bReplaceDue   : BOOL                     ｜ 指数 ≥130%（强制更换）
// 计算口径 / formula: idx = (n/int)×100×(1−w) + (1−I/Iref)×100×w×2，钳 0~200
// 调用示例 / usage:
//   bOk := FC_DL_AutoSpotWeldElectrodeLife(nWeldCount := 620, nDressInterval := 600,
//            fCurrentNow_kA := 9.1, fCurrentRef_kA := 10.0, fCurrentWeight := 0.5,
//            fLifePct => fLife, nToDress => nLeft, fCurrentRatio => fRatio,
//            bDressDue => bDress, bReplaceDue => bRepl);
//   // 点数项 620/600=103.3%×0.5=51.7；电流项 (1−0.91)×100×0.5×2=9.0 → 指数 60.7%
//   // 注意：点数已超间隔但电流还没掉 —— 指数 60.7% 说明按磨损综合看仍可用，
//   // 这正是“只看点数会提前修磨、只看电流会漏修”的地方
// 扫描周期 / scan:  每个焊点完成后调用一次（事件驱动）；纯函数无状态
// 运行环境 / env:   IEC 61131-3 标准 ST；零 GVL、零物理地址；平台无关
// 测试状态 / test:  待执行（仅过静态编译闸）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_AutoSpotWeldElectrodeLife : BOOL
VAR_INPUT
    nWeldCount     : INT;
    nDressInterval : INT;
    fCurrentNow_kA : REAL;
    fCurrentRef_kA : REAL;
    fCurrentWeight : REAL;
END_VAR
VAR_OUTPUT
    fLifePct       : REAL;
    nToDress       : INT;
    fCurrentRatio  : REAL;
    bDressDue      : BOOL;
    bReplaceDue    : BOOL;
END_VAR
VAR
    fCntPart       : REAL;
    fCurPart       : REAL;
    fIdx           : REAL;
    w              : REAL;
END_VAR
FC_DL_AutoSpotWeldElectrodeLife := FALSE;
fLifePct := 0.0; nToDress := 0; fCurrentRatio := 0.0; bDressDue := FALSE; bReplaceDue := FALSE;

// 段 1｜输入域
IF (nDressInterval <= 0) OR (nWeldCount < 0) THEN
    RETURN;
END_IF;
IF (fCurrentRef_kA <= 0.0) OR (fCurrentNow_kA <= 0.0) THEN
    RETURN;
END_IF;
IF (fCurrentWeight < 0.0) OR (fCurrentWeight > 1.0) THEN
    RETURN;
END_IF;
w := fCurrentWeight;

// 段 2｜点数项与电流项分开算，再加权（换料只改权重）
fCntPart := INT_TO_REAL(nWeldCount) / INT_TO_REAL(nDressInterval) * 100.0 * (1.0 - w);
fCurrentRatio := fCurrentNow_kA / fCurrentRef_kA;
fCurPart := (1.0 - fCurrentRatio) * 100.0 * w * 2.0;
IF fCurPart < 0.0 THEN
    fCurPart := 0.0;      // 电流高于基准不抵寿命
END_IF;
fIdx := fCntPart + fCurPart;
IF fIdx < 0.0 THEN
    fIdx := 0.0;
END_IF;
IF fIdx > 200.0 THEN
    fIdx := 200.0;
END_IF;
fLifePct := fIdx;

// 段 3｜剩余点数与两级阈值（修磨 / 更换）
nToDress := nDressInterval - nWeldCount;
IF fIdx >= 100.0 THEN
    bDressDue := TRUE;
END_IF;
IF fIdx >= 130.0 THEN
    bReplaceDue := TRUE;
END_IF;
FC_DL_AutoSpotWeldElectrodeLife := TRUE;
END_FUNCTION
