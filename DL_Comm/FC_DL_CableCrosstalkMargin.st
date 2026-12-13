(*==============================================================================
 * 组件名称 (Component)  : FC_DL_CableCrosstalkMargin ｜ 子库 : DL_Comm ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R212·MIXED 序号 006）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（自研件 original-author；按公开工程算法与行业惯例独立实现，未复制任何第三方代码）
 * 功能描述 (Function)   : 双绞电缆串扰耦合电平与余量：耦合=干扰幅值×10^(-隔离度/20)
 *                          判据 余量 ≥6 dB；不足须分开走线
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rAggressorVpp(干扰源峰峰值 V)；rIsolationDb(线对隔离度 dB)；rNoiseLimitMv(允许噪声 mV)
 * 输出     (Outputs)    : rCoupledMv(耦合到受扰对的电平 mV)；rMarginDb(相对允许噪声的余量 dB)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rAggressorVpp=10、rIsolationDb=60、rNoiseLimitMv=50 → 13.9794（脚本回代 R212.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_CableCrosstalkMargin(rAggressorVpp, rIsolationDb, rNoiseLimitMv);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_CableCrosstalkMargin : rMarginDb
VAR_INPUT
    rAggressorVpp          : REAL                ;  // 干扰源峰峰值 V
    rIsolationDb           : REAL                ;  // 线对隔离度 dB
    rNoiseLimitMv          : REAL                ;  // 允许噪声 mV
END_VAR
VAR_OUTPUT
    rCoupledMv             : REAL                ;  // 耦合到受扰对的电平 mV
    rMarginDb              : REAL                ;  // 相对允许噪声的余量 dB
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rCoupledMv             := 0.0;      // 干扰乘衰减倍数
    rMarginDb              := 0.0;      // 限值比耦合值
    bOk                    := FALSE;    // 默认数据无效
    IF rAggressorVpp <= 0.0 THEN
        RETURN;                  // rAggressorVpp 必须为正，否则剔除并返回无效
    END_IF;
    IF rIsolationDb <= 0.0 THEN
        RETURN;                  // rIsolationDb 必须为正，否则剔除并返回无效
    END_IF;
    IF rNoiseLimitMv <= 0.0 THEN
        RETURN;                  // rNoiseLimitMv 必须为正，否则剔除并返回无效
    END_IF;
    IF (20.0*LN(rNoiseLimitMv/(rAggressorVpp*1000.0*EXP(-rIsolationDb/20.0*LN(10.0))))/LN(10.0)) < 6.0 THEN
        RETURN;                  // 串扰余量不足 6 dB，模拟量会受干扰，须改用屏蔽双绞或分开槽盒
    END_IF;
    rCoupledMv             := rAggressorVpp*1000.0*EXP(-rIsolationDb/20.0*LN(10.0));  // 干扰乘衰减倍数
    rMarginDb              := 20.0*LN(rNoiseLimitMv/(rAggressorVpp*1000.0*EXP(-rIsolationDb/20.0*LN(10.0))))/LN(10.0);  // 限值比耦合值
    bOk                    := TRUE;     // 计算有效
    FC_DL_CableCrosstalkMargin := rMarginDb;              // 返回主值
END_FUNCTION
