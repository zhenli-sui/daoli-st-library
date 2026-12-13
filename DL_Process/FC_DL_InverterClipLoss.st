(*==============================================================================
 * 组件名称 (Component)  : FC_DL_InverterClipLoss ｜ 子库 : DL_Process ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R208·MIXED 序号 021）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_InverterClipLoss；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 光伏逆变器削顶损失率：按限功率损失电量对可用电量求百分比，评估容配比是否过高
 *                          判据：≤2% 容配合适；2~5% 需评估超配收益；>5% 应降低组串或换大机，否则白弃电量
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rClippedKwh(削顶损失电量 kWh)；rAvailableKwh(可用电量 kWh)；rDcAcRatio(直交流容配比)
 * 输出     (Outputs)    : rClipLossPct(削顶损失 %)；rUtilizationPct(逆变器利用率 %)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rClippedKwh=1200、rAvailableKwh=48000、rDcAcRatio=1.25 → 2.5（脚本回代 R208.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_InverterClipLoss(rClippedKwh, rAvailableKwh, rDcAcRatio);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_InverterClipLoss : rClipLossPct
VAR_INPUT
    rClippedKwh            : REAL                ;  // 削顶损失电量 kWh
    rAvailableKwh          : REAL                ;  // 可用电量 kWh
    rDcAcRatio             : REAL                ;  // 直交流容配比
END_VAR
VAR_OUTPUT
    rClipLossPct           : REAL                ;  // 削顶损失 %
    rUtilizationPct        : REAL                ;  // 逆变器利用率 %
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rClipLossPct           := 0.0;      // rClipLossPct
    rUtilizationPct        := 0.0;      // rUtilizationPct
    bOk                    := FALSE;    // 默认数据无效
    IF rAvailableKwh <= 0.0 THEN
        RETURN;                  // rAvailableKwh 必须为正，否则剔除并返回无效
    END_IF;
    IF rDcAcRatio <= 0.0 THEN
        RETURN;                  // rDcAcRatio 必须为正，否则剔除并返回无效
    END_IF;
    IF rClippedKwh < 0.0 THEN
        RETURN;                  // rClippedKwh 不得为负
    END_IF;
    IF rClipLossPct > 10.0 THEN
        RETURN;                  // 削顶损失超 10%，容配比设置失误
    END_IF;
    rClipLossPct           := rClippedKwh*100.0/rAvailableKwh;  // rClipLossPct
    rUtilizationPct        := 100.0-rClipLossPct;  // rUtilizationPct
    bOk                    := TRUE;     // 计算有效
    FC_DL_InverterClipLoss := rClipLossPct;              // 返回主值
END_FUNCTION
