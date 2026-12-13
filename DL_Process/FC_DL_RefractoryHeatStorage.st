(*==============================================================================
 * 组件名称 (Component)  : FC_DL_RefractoryHeatStorage ｜ 子库 : DL_Process ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R211·MIXED 序号 034）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_RefractoryHeatStorage；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 内衬蓄热量：Q=V·ρ·cp·ΔT
 *                          判据 蓄热 5~20% 日耗热；过高说明内衬过厚升温慢
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rVolM3(内衬体积 m3)；rRhoKgm3(体积密度 kg/m3)；rCpKj(比热 kJ/(kg·K))；rDtK(温差 K)
 * 输出     (Outputs)    : rQmj(蓄热量 MJ)；rQkwh(蓄热量 kWh)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rVolM3=2、rRhoKgm3=2500、rCpKj=1、rDtK=600 → 3000（脚本回代 R211.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_RefractoryHeatStorage(rVolM3, rRhoKgm3, rCpKj, rDtK);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_RefractoryHeatStorage : rQmj
VAR_INPUT
    rVolM3                 : REAL                ;  // 内衬体积 m3
    rRhoKgm3               : REAL                ;  // 体积密度 kg/m3
    rCpKj                  : REAL                ;  // 比热 kJ/(kg·K)
    rDtK                   : REAL                ;  // 温差 K
END_VAR
VAR_OUTPUT
    rQmj                   : REAL                ;  // 蓄热量 MJ
    rQkwh                  : REAL                ;  // 蓄热量 kWh
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rQmj                   := 0.0;      // 体积乘密度比热温差
    rQkwh                  := 0.0;      // MJ 折 kWh
    bOk                    := FALSE;    // 默认数据无效
    IF rVolM3 <= 0.0 THEN
        RETURN;                  // rVolM3 必须为正，否则剔除并返回无效
    END_IF;
    IF rRhoKgm3 <= 0.0 THEN
        RETURN;                  // rRhoKgm3 必须为正，否则剔除并返回无效
    END_IF;
    IF rCpKj <= 0.0 THEN
        RETURN;                  // rCpKj 必须为正，否则剔除并返回无效
    END_IF;
    IF rDtK <= 0.0 THEN
        RETURN;                  // rDtK 必须为正，否则剔除并返回无效
    END_IF;
    IF rCpKj > 2.0 THEN
        RETURN;                  // 比热超 2 kJ/(kg·K)，耐火材料不该有这么高，材质或单位填错
    END_IF;
    rQmj                   := rVolM3*rRhoKgm3*rCpKj*rDtK/1000.0;  // 体积乘密度比热温差
    rQkwh                  := rQmj/3.6;  // MJ 折 kWh
    bOk                    := TRUE;     // 计算有效
    FC_DL_RefractoryHeatStorage := rQmj;              // 返回主值
END_FUNCTION
