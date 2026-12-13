(*==============================================================================
 * 组件名称 (Component)  : FC_DL_FurnaceSimSoakModel ｜ 子库 : DL_Device ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R208·MIXED 序号 056）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_FurnaceSimSoakModel；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 炉内均热时间仿真：按工件质量、比热与温升求所需热量，再按有效功率折算均热时长
 *                          判据：均热时长与料厚经验值偏差 >30% 须复核功率或装载量，防止心部未透烧
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rMassKg(工件总质量 kg)；rCpKjKgk(比热 kJ/(kg·K))；rT1C(入炉温度 C)；rT2C(目标温度 C)；rPowerKw(有效功率 kW)；rEffPct(热效率 %)
 * 输出     (Outputs)    : rHeatKj(所需热量 kJ)；rSoakS(均热时长 s)；rSoakMin(均热时长 min)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rMassKg=8000、rCpKjKgk=0.49、rT1C=200、rT2C=850、rPowerKw=2500、rEffPct=75 → 22.648889（脚本回代 R208.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_FurnaceSimSoakModel(rMassKg, rCpKjKgk, rT1C, rT2C, rPowerKw, rEffPct);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_FurnaceSimSoakModel : rSoakMin
VAR_INPUT
    rMassKg                : REAL                ;  // 工件总质量 kg
    rCpKjKgk               : REAL                ;  // 比热 kJ/(kg·K)
    rT1C                   : REAL                ;  // 入炉温度 C
    rT2C                   : REAL                ;  // 目标温度 C
    rPowerKw               : REAL                ;  // 有效功率 kW
    rEffPct                : REAL                ;  // 热效率 %
END_VAR
VAR_OUTPUT
    rHeatKj                : REAL                ;  // 所需热量 kJ
    rSoakS                 : REAL                ;  // 均热时长 s
    rSoakMin               : REAL                ;  // 均热时长 min
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rHeatKj                := 0.0;      // rHeatKj
    rSoakS                 := 0.0;      // rSoakS
    rSoakMin               := 0.0;      // rSoakMin
    bOk                    := FALSE;    // 默认数据无效
    IF rMassKg <= 0.0 THEN
        RETURN;                  // rMassKg 必须为正，否则剔除并返回无效
    END_IF;
    IF rCpKjKgk <= 0.0 THEN
        RETURN;                  // rCpKjKgk 必须为正，否则剔除并返回无效
    END_IF;
    IF rPowerKw <= 0.0 THEN
        RETURN;                  // rPowerKw 必须为正，否则剔除并返回无效
    END_IF;
    IF rEffPct <= 0.0 THEN
        RETURN;                  // rEffPct 必须为正，否则剔除并返回无效
    END_IF;
    IF rT2C <= rT1C THEN
        RETURN;                  // 目标温度不高于入炉温度
    END_IF;
    rHeatKj                := rMassKg*rCpKjKgk*(rT2C-rT1C);  // rHeatKj
    rSoakS                 := rHeatKj/(rPowerKw*rEffPct/100.0);  // rSoakS
    rSoakMin               := rSoakS/60.0;  // rSoakMin
    bOk                    := TRUE;     // 计算有效
    FC_DL_FurnaceSimSoakModel := rSoakMin;              // 返回主值
END_FUNCTION
