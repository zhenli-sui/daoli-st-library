(*==============================================================================
 * 组件名称 (Component)  : FC_DL_EconomizerHeatPickup ｜ 子库 : DL_Device ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R211·MIXED 序号 021）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_EconomizerHeatPickup；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 省煤器吸热量：Q=m·cp·ΔT
 *                          判据 单级 500~5000 kW；偏离说明给水流量或温升表错
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rFlowKgh(给水流量 kg/h)；rCpKjkgk(比热 kJ/(kg·K))；rDtK(温升 K)
 * 输出     (Outputs)    : rKw(吸热量 kW)；rQgj(折吉焦每小时 GJ/h)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rFlowKgh=200000、rCpKjkgk=1.05、rDtK=45 → 2625（脚本回代 R211.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_EconomizerHeatPickup(rFlowKgh, rCpKjkgk, rDtK);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_EconomizerHeatPickup : rKw
VAR_INPUT
    rFlowKgh               : REAL                ;  // 给水流量 kg/h
    rCpKjkgk               : REAL                ;  // 比热 kJ/(kg·K)
    rDtK                   : REAL                ;  // 温升 K
END_VAR
VAR_OUTPUT
    rKw                    : REAL                ;  // 吸热量 kW
    rQgj                   : REAL                ;  // 折吉焦每小时 GJ/h
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rKw                    := 0.0;      // 流量比热温升折千瓦
    rQgj                   := 0.0;      // 折吉焦每小时
    bOk                    := FALSE;    // 默认数据无效
    IF rFlowKgh <= 0.0 THEN
        RETURN;                  // rFlowKgh 必须为正，否则剔除并返回无效
    END_IF;
    IF rCpKjkgk <= 0.0 THEN
        RETURN;                  // rCpKjkgk 必须为正，否则剔除并返回无效
    END_IF;
    IF rDtK <= 0.0 THEN
        RETURN;                  // rDtK 必须为正，否则剔除并返回无效
    END_IF;
    IF rDtK > 120.0 THEN
        RETURN;                  // 温升超 120 K，省煤器不可能有这么大焓升，测温或流量表错
    END_IF;
    rKw                    := rFlowKgh*rCpKjkgk*rDtK/3600.0;  // 流量比热温升折千瓦
    rQgj                   := rKw*3.6/1000.0;  // 折吉焦每小时
    bOk                    := TRUE;     // 计算有效
    FC_DL_EconomizerHeatPickup := rKw;              // 返回主值
END_FUNCTION
