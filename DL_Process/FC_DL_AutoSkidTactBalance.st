(*==============================================================================
 * 组件名称 (Component)  : FC_DL_AutoSkidTactBalance
 * 类型 (Type)           : FC（纯函数）
 * 目录 (Category)       : DL_Process ｜ 桶 B7 行业应用·汽车·总装节拍
 * 功能 (Function)       :
 *   滑橇（工位）节拍平衡：找瓶颈工位、算线体产出率与平衡损失。
 *   产出率按瓶颈算而不是按平均：平均 55 s 但有一个工位 72 s，线体就是 50 台/h，
 *   报平均值会让产能规划虚高 20% 以上。
 *   平衡损失 =（n×Tmax − ΣT）/（n×Tmax），是判断“该加人还是该拆工序”的依据：
 *   损失 >15% 说明工位划分本身有问题，先重排工序再谈加设备。
 *   与目标节拍比较只做提示不做判定，因为目标节拍会随排产变化。
 * 溯源 (Origin)         : 道莅自研 · clean-room · 依据GB/T 19804（焊接结构一般尺寸公差）、ISO 14373（点焊工艺评定）、AWS D8.9M（电阻点焊质量检验）、GB/T 9286（漆膜附着力）、ISO 12944（防腐涂装）、GB 24409（车辆涂料 VOC）、GB/T 16823（螺纹紧固件拧紧）、VDA 6.3（过程审核）、IATF 16949；精益生产节拍与线平衡（Takt Time / Line Balancing，VDI 2860）、IATF 16949 第 8.5.1.5 节（总效率 OEE）
 * 许可证 (License)      : MIT
 * 平台映射 (Porting)    : CODESYS 3.5 / TwinCAT 3 / 汇川 AM / S7-1500；仅 REAL/BOOL/INT
 * 接口约定 (Contract)   : 纯函数；工位数越界或任一周期 ≤0 返回 FALSE
 * 轮次 (Round)          : AUTHOR-R148 ｜ 版本 (Version) : 1.0.0
 *=============================================================================*)
// 参数说明 / Parameter reference
// [IN  ] nStations     : INT                      ｜ 工位数 2..16
// [IN  ] aCycle_s      : ARRAY[0..15] OF REAL     ｜ 各工位实测周期 s
// [IN  ] fTaktTarget_s : REAL                     ｜ 目标节拍 s
// [OUT ] fBottleneck_s : REAL                     ｜ 瓶颈周期 s
// [OUT ] nBnIdx        : INT                      ｜ 瓶颈工位索引（0 基）
// [OUT ] fLineRate     : REAL                     ｜ 线体产出率 台/h
// [OUT ] fBalanceLoss  : REAL                     ｜ 平衡损失 %
// [OUT ] bTaktOk       : BOOL                     ｜ 瓶颈周期 ≤ 目标节拍
// 计算口径 / formula: Tmax=max(Ti)；rate=3600/Tmax；loss=(n×Tmax−ΣT)/(n×Tmax)×100
// 调用示例 / usage:
//   bOk := FC_DL_AutoSkidTactBalance(nStations := 8, aCycle_s := aC,
//            fTaktTarget_s := 60.0, fBottleneck_s => fBn, nBnIdx => nIdx,
//            fLineRate => fR, fBalanceLoss => fL, bTaktOk => bT);
//   // 8 工位 [52,55,48,72,58,51,49,60]：瓶颈 72 s → 50 台/h；ΣT=445，loss=(576−445)/576=22.7%
//   // 22.7% > 15% → 先重排工序（把 72 s 工位拆两半）而不是加设备
// 扫描周期 / scan:  每班或每 30 min 统计一次；纯函数无状态
// 运行环境 / env:   IEC 61131-3 标准 ST；零 GVL、零物理地址；平台无关
// 测试状态 / test:  待执行（仅过静态编译闸）
// ---------------------------------------------------------------------------
FUNCTION FC_DL_AutoSkidTactBalance : BOOL
VAR_INPUT
    nStations      : INT;
    aCycle_s       : ARRAY[0..15] OF REAL;
    fTaktTarget_s  : REAL;
END_VAR
VAR_OUTPUT
    fBottleneck_s  : REAL;
    nBnIdx         : INT;
    fLineRate      : REAL;
    fBalanceLoss   : REAL;
    bTaktOk        : BOOL;
END_VAR
VAR
    i              : INT;
    fMax           : REAL;
    nMaxIdx        : INT;
    fSum           : REAL;
END_VAR
FC_DL_AutoSkidTactBalance := FALSE;
fBottleneck_s := 0.0; nBnIdx := -1; fLineRate := 0.0; fBalanceLoss := 0.0; bTaktOk := FALSE;

// 段 1｜输入域
IF (nStations < 2) OR (nStations > 16) THEN
    RETURN;
END_IF;
IF fTaktTarget_s <= 0.0 THEN
    RETURN;
END_IF;

// 段 2｜瓶颈与合计
fMax := 0.0;
nMaxIdx := -1;
fSum := 0.0;
FOR i := 0 TO nStations - 1 DO
    IF (aCycle_s[i] <= 0.0) OR (aCycle_s[i] > 3600.0) THEN
        RETURN;
    END_IF;
    fSum := fSum + aCycle_s[i];
    IF aCycle_s[i] > fMax THEN
        fMax := aCycle_s[i];
        nMaxIdx := i;
    END_IF;
END_FOR;
fBottleneck_s := fMax;
nBnIdx := nMaxIdx;

// 段 3｜产出率按瓶颈算，不按平均
fLineRate := 3600.0 / fMax;

// 段 4｜平衡损失：判断该重排工序还是加设备
fBalanceLoss := (INT_TO_REAL(nStations) * fMax - fSum) / (INT_TO_REAL(nStations) * fMax) * 100.0;
IF fBalanceLoss < 0.0 THEN
    fBalanceLoss := 0.0;
END_IF;
IF fMax <= fTaktTarget_s THEN
    bTaktOk := TRUE;
END_IF;
FC_DL_AutoSkidTactBalance := TRUE;
END_FUNCTION
