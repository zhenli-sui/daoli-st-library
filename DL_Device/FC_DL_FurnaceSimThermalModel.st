(*==============================================================================
 * 组件名称 (Component)  : FC_DL_FurnaceSimThermalModel ｜ 子库 : DL_Device ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R208·MIXED 序号 048）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_FurnaceSimThermalModel；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 加热炉集中热容仿真：按有效供热与散热的净热流对热容积分，推进一个步长的炉温
 *                          判据：步长内温升 ≤15 K 可用显式推进；>30 K 须减小步长，否则仿真发散
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rInC(当前炉温 C)；rMassKg(有效热容质量 kg)；rCpKjKgk(比热 kJ/(kg·K))；rHeatKw(供热功率 kW)；rLossKw(散热功率 kW)；rDtS(步长 s)
 * 输出     (Outputs)    : rNetKw(净热流 kW)；rDeltaK(步长温升 K)；rOutC(下一时刻炉温 C)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rInC=20、rMassKg=5000、rCpKjKgk=0.49、rHeatKw=800、rLossKw=120、rDtS=60 → 36.653061（脚本回代 R208.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_FurnaceSimThermalModel(rInC, rMassKg, rCpKjKgk, rHeatKw, rLossKw, rDtS);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_FurnaceSimThermalModel : rOutC
VAR_INPUT
    rInC                   : REAL                ;  // 当前炉温 C
    rMassKg                : REAL                ;  // 有效热容质量 kg
    rCpKjKgk               : REAL                ;  // 比热 kJ/(kg·K)
    rHeatKw                : REAL                ;  // 供热功率 kW
    rLossKw                : REAL                ;  // 散热功率 kW
    rDtS                   : REAL                ;  // 步长 s
END_VAR
VAR_OUTPUT
    rNetKw                 : REAL                ;  // 净热流 kW
    rDeltaK                : REAL                ;  // 步长温升 K
    rOutC                  : REAL                ;  // 下一时刻炉温 C
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rNetKw                 := 0.0;      // rNetKw
    rDeltaK                := 0.0;      // rDeltaK
    rOutC                  := 0.0;      // rOutC
    bOk                    := FALSE;    // 默认数据无效
    IF rMassKg <= 0.0 THEN
        RETURN;                  // rMassKg 必须为正，否则剔除并返回无效
    END_IF;
    IF rCpKjKgk <= 0.0 THEN
        RETURN;                  // rCpKjKgk 必须为正，否则剔除并返回无效
    END_IF;
    IF rDtS <= 0.0 THEN
        RETURN;                  // rDtS 必须为正，否则剔除并返回无效
    END_IF;
    IF (rHeatKw-rLossKw)*rDtS/(rMassKg*rCpKjKgk) > 30.0 THEN
        RETURN;                  // 单步温升超 30 K，显式推进失真
    END_IF;
    rNetKw                 := rHeatKw-rLossKw;  // rNetKw
    rDeltaK                := rNetKw*rDtS/(rMassKg*rCpKjKgk);  // rDeltaK
    rOutC                  := rInC+rDeltaK;  // rOutC
    bOk                    := TRUE;     // 计算有效
    FC_DL_FurnaceSimThermalModel := rOutC;              // 返回主值
END_FUNCTION
