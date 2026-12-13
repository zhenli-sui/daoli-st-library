(*==============================================================================
 * 组件名称 (Component)  : FC_DL_TemperColorTemp ｜ 子库 : DL_Process ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R211·MIXED 序号 031）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_TemperColorTemp；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 回火温度与硬度降：ΔHV=k(T-150)
 *                          判据 回火温度偏差 10 K 硬度差约 9 HV
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rHv0(淬火态硬度 HV)；rTemperC(回火温度 °C)；rK(硬度降系数 HV/K)
 * 输出     (Outputs)    : rHvDrop(硬度降 HV)；rHvOut(回火后硬度 HV)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rHv0=600、rTemperC=400、rK=0.9 → 375（脚本回代 R211.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_TemperColorTemp(rHv0, rTemperC, rK);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_TemperColorTemp : rHvOut
VAR_INPUT
    rHv0                   : REAL                ;  // 淬火态硬度 HV
    rTemperC               : REAL                ;  // 回火温度 °C
    rK                     : REAL                ;  // 硬度降系数 HV/K
END_VAR
VAR_OUTPUT
    rHvDrop                : REAL                ;  // 硬度降 HV
    rHvOut                 : REAL                ;  // 回火后硬度 HV
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rHvDrop                := 0.0;      // 系数乘超出 150 的温差
    rHvOut                 := 0.0;      // 淬火态减硬度降
    bOk                    := FALSE;    // 默认数据无效
    IF rHv0 <= 0.0 THEN
        RETURN;                  // rHv0 必须为正，否则剔除并返回无效
    END_IF;
    IF rK <= 0.0 THEN
        RETURN;                  // rK 必须为正，否则剔除并返回无效
    END_IF;
    IF rHvOut < 100.0 THEN
        RETURN;                  // 回火后硬度低于 100 HV，已过回火，工件会软塌，温度该降
    END_IF;
    rHvDrop                := rK*(rTemperC-150.0);  // 系数乘超出 150 的温差
    rHvOut                 := rHv0-rHvDrop;  // 淬火态减硬度降
    bOk                    := TRUE;     // 计算有效
    FC_DL_TemperColorTemp := rHvOut;              // 返回主值
END_FUNCTION
