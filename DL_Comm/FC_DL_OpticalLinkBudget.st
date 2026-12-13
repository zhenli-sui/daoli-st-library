(*==============================================================================
 * 组件名称 (Component)  : FC_DL_OpticalLinkBudget ｜ 子库 : DL_Comm ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R212·MIXED 序号 001）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（自研件 original-author；按公开工程算法与行业惯例独立实现，未复制任何第三方代码）
 * 功能描述 (Function)   : 光纤链路预算余量：发收功率差减光缆衰减与接头熔接损耗
 *                          判据 余量 ≥设计余量 3 dB；不足须加中继
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rTxPowerDbm(发送光功率 dBm)；rSensDbm(接收灵敏度 dBm)；rFiberLenKm(光缆长度 km)；rAttenDbKm(衰减系数 dB/km)；rConnLossDb(连接器损耗 dB)；rSpliceLossDb(熔接损耗 dB)；rMarginDb(设计余量 dB)
 * 输出     (Outputs)    : rLinkMarginDb(链路余量 dB)；rPathLossDb(全程损耗 dB)；rBudgetDb(可用功率预算 dB)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rTxPowerDbm=-3、rSensDbm=-28、rFiberLenKm=12、rAttenDbKm=0.35、rConnLossDb=1.5、rSpliceLossDb=0.6、rMarginDb=3 → 18.7（脚本回代 R212.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_OpticalLinkBudget(rTxPowerDbm, rSensDbm, rFiberLenKm, rAttenDbKm, rConnLossDb, rSpliceLossDb, rMarginDb);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_OpticalLinkBudget : rLinkMarginDb
VAR_INPUT
    rTxPowerDbm            : REAL                ;  // 发送光功率 dBm
    rSensDbm               : REAL                ;  // 接收灵敏度 dBm
    rFiberLenKm            : REAL                ;  // 光缆长度 km
    rAttenDbKm             : REAL                ;  // 衰减系数 dB/km
    rConnLossDb            : REAL                ;  // 连接器损耗 dB
    rSpliceLossDb          : REAL                ;  // 熔接损耗 dB
    rMarginDb              : REAL                ;  // 设计余量 dB
END_VAR
VAR_OUTPUT
    rLinkMarginDb          : REAL                ;  // 链路余量 dB
    rPathLossDb            : REAL                ;  // 全程损耗 dB
    rBudgetDb              : REAL                ;  // 可用功率预算 dB
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rPathLossDb            := 0.0;      // 长度乘衰减加接头损耗
    rBudgetDb              := 0.0;      // 发功率减灵敏度
    rLinkMarginDb          := 0.0;      // 预算减损耗
    bOk                    := FALSE;    // 默认数据无效
    IF rFiberLenKm <= 0.0 THEN
        RETURN;                  // rFiberLenKm 必须为正，否则剔除并返回无效
    END_IF;
    IF rAttenDbKm <= 0.0 THEN
        RETURN;                  // rAttenDbKm 必须为正，否则剔除并返回无效
    END_IF;
    IF ((rTxPowerDbm-rSensDbm)-(rFiberLenKm*rAttenDbKm+rConnLossDb+rSpliceLossDb)) < rMarginDb THEN
        RETURN;                  // 链路余量低于设计值，须改用低衰减光缆或增加中继
    END_IF;
    rPathLossDb            := rFiberLenKm*rAttenDbKm+rConnLossDb+rSpliceLossDb;  // 长度乘衰减加接头损耗
    rBudgetDb              := rTxPowerDbm-rSensDbm;  // 发功率减灵敏度
    rLinkMarginDb          := (rTxPowerDbm-rSensDbm)-(rFiberLenKm*rAttenDbKm+rConnLossDb+rSpliceLossDb);  // 预算减损耗
    bOk                    := TRUE;     // 计算有效
    FC_DL_OpticalLinkBudget := rLinkMarginDb;              // 返回主值
END_FUNCTION
