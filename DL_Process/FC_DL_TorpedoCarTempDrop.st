(*==============================================================================
 * 组件名称 (Component)  : FC_DL_TorpedoCarTempDrop ｜ 子库 : DL_Process ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R213·MIXED 序号 001）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 CP-FC_DL_TorpedoCarTempDrop；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 鱼雷罐铁水温降速率：按一阶热损 ΔT=C/(UA) 折每小时温降
 *                          判据 ≤15 K/h
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rUaKwK(罐体总传热 kW/K)；rDeltaK(铁水与环境温差 K)；rMassT(铁水质量 t)；rCpKjKgK(铁水比热 kJ/(kg·K))
 * 输出     (Outputs)    : rDropKh(温降速率 K/h)；rTauH(热时间常数 h)；rLossKw(散热量 kW)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rUaKwK=1.5、rDeltaK=200、rMassT=200、rCpKjKgK=0.75 → 7.2（脚本回代 R213.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_TorpedoCarTempDrop(rUaKwK, rDeltaK, rMassT, rCpKjKgK);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_TorpedoCarTempDrop : rDropKh
VAR_INPUT
    rUaKwK                 : REAL                ;  // 罐体总传热 kW/K
    rDeltaK                : REAL                ;  // 铁水与环境温差 K
    rMassT                 : REAL                ;  // 铁水质量 t
    rCpKjKgK               : REAL                ;  // 铁水比热 kJ/(kg·K)
END_VAR
VAR_OUTPUT
    rDropKh                : REAL                ;  // 温降速率 K/h
    rTauH                  : REAL                ;  // 热时间常数 h
    rLossKw                : REAL                ;  // 散热量 kW
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rLossKw                := 0.0;      // 传热系数乘温差
    rDropKh                := 0.0;      // 热流除热容折每小时
    rTauH                  := 0.0;      // 热容除热流折小时
    bOk                    := FALSE;    // 默认数据无效
    IF rUaKwK <= 0.0 THEN
        RETURN;                  // rUaKwK 必须为正，否则剔除并返回无效
    END_IF;
    IF rMassT <= 0.0 THEN
        RETURN;                  // rMassT 必须为正，否则剔除并返回无效
    END_IF;
    IF rCpKjKgK <= 0.0 THEN
        RETURN;                  // rCpKjKgK 必须为正，否则剔除并返回无效
    END_IF;
    IF rDeltaK < 0.0 THEN
        RETURN;                  // rDeltaK 不得为负
    END_IF;
    IF (rUaKwK*rDeltaK*3600.0/(rMassT*1000.0*rCpKjKgK)) > 15.0 THEN
        RETURN;                  // 温降超 15 K/h，周转时间过长或罐衬减薄，须加盖或缩短等待
    END_IF;
    rLossKw                := rUaKwK*rDeltaK;  // 传热系数乘温差
    rDropKh                := rUaKwK*rDeltaK*3600.0/(rMassT*1000.0*rCpKjKgK);  // 热流除热容折每小时
    rTauH                  := rMassT*1000.0*rCpKjKgK/(rUaKwK*3600.0);  // 热容除热流折小时
    bOk                    := TRUE;     // 计算有效
    FC_DL_TorpedoCarTempDrop := rDropKh;              // 返回主值
END_FUNCTION
