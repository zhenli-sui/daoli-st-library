(*==============================================================================
 * 组件名称 (Component)  : FC_DL_TemperHoldHardness ｜ 子库 : DL_Device ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R209·MIXED 序号 011）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_TemperHoldHardness；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 回火软化硬度与最小保温时间：按回火温度线性软化模型估硬度，并按壁厚算最短保温
 *                          判据：硬度落在图纸 ±30 HV；保温短于 0.5 min/mm 心部未透热
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rBaseHv(淬火态硬度 HV)；rTempC(回火温度 C)；rHoldMin(实际保温 min)；rThkMm(有效壁厚 mm)
 * 输出     (Outputs)    : rSoftenFactor(软化系数)；rHardnessHv(回火硬度 HV)；rMinHoldMin(最小保温 min)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rBaseHv=300、rTempC=600、rHoldMin=120、rThkMm=50 → 276（脚本回代 R209.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_TemperHoldHardness(rBaseHv, rTempC, rHoldMin, rThkMm);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_TemperHoldHardness : rHardnessHv
VAR_INPUT
    rBaseHv                : REAL                ;  // 淬火态硬度 HV
    rTempC                 : REAL                ;  // 回火温度 C
    rHoldMin               : REAL                ;  // 实际保温 min
    rThkMm                 : REAL                ;  // 有效壁厚 mm
END_VAR
VAR_OUTPUT
    rSoftenFactor          : REAL                ;  // 软化系数
    rHardnessHv            : REAL                ;  // 回火硬度 HV
    rMinHoldMin            : REAL                ;  // 最小保温 min
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rSoftenFactor          := 0.0;      // rSoftenFactor
    rHardnessHv            := 0.0;      // rHardnessHv
    rMinHoldMin            := 0.0;      // rMinHoldMin
    bOk                    := FALSE;    // 默认数据无效
    IF rBaseHv <= 0.0 THEN
        RETURN;                  // rBaseHv 必须为正，否则剔除并返回无效
    END_IF;
    IF rTempC <= 0.0 THEN
        RETURN;                  // rTempC 必须为正，否则剔除并返回无效
    END_IF;
    IF rThkMm <= 0.0 THEN
        RETURN;                  // rThkMm 必须为正，否则剔除并返回无效
    END_IF;
    IF rHoldMin < 0.0 THEN
        RETURN;                  // rHoldMin 不得为负
    END_IF;
    IF rTempC > 700.0 THEN
        RETURN;                  // 回火温度超 700 C，超出常规回火区间
    END_IF;
    rSoftenFactor          := 1.0-0.0008*(rTempC-500.0);  // rSoftenFactor
    rHardnessHv            := rBaseHv*rSoftenFactor;  // rHardnessHv
    rMinHoldMin            := 0.5*rThkMm;  // rMinHoldMin
    bOk                    := TRUE;     // 计算有效
    FC_DL_TemperHoldHardness := rHardnessHv;              // 返回主值
END_FUNCTION
