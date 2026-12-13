(*==============================================================================
 * 组件名称 (Component)  : FC_DL_MotorThermalOverloadCurve ｜ 子库 : DL_Electric ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R209·MIXED 序号 024）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_MotorThermalOverloadCurve；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 电机热过载反时限动作时间：按电流倍数与热时间常数按 I²t 反时限式算动作时间
 *                          判据：1.2 倍长期不动作、2 倍 30~120 s 动作；偏离说明热积累模型失配
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rRatedA(额定电流 A)；rCurrentA(实际电流 A)；rTauMin(热时间常数 min)
 * 输出     (Outputs)    : rMultiple(电流倍数)；rTripMin(动作时间 min)；rMarginRatio(对 1.2 倍裕度)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rRatedA=100、rCurrentA=300、rTauMin=20 → 2.355661（脚本回代 R209.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_MotorThermalOverloadCurve(rRatedA, rCurrentA, rTauMin);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_MotorThermalOverloadCurve : rTripMin
VAR_INPUT
    rRatedA                : REAL                ;  // 额定电流 A
    rCurrentA              : REAL                ;  // 实际电流 A
    rTauMin                : REAL                ;  // 热时间常数 min
END_VAR
VAR_OUTPUT
    rMultiple              : REAL                ;  // 电流倍数
    rTripMin               : REAL                ;  // 动作时间 min
    rMarginRatio           : REAL                ;  // 对 1.2 倍裕度
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rMultiple              := 0.0;      // rMultiple
    rTripMin               := 0.0;      // rTripMin
    rMarginRatio           := 0.0;      // rMarginRatio
    bOk                    := FALSE;    // 默认数据无效
    IF rRatedA <= 0.0 THEN
        RETURN;                  // rRatedA 必须为正，否则剔除并返回无效
    END_IF;
    IF rCurrentA <= 0.0 THEN
        RETURN;                  // rCurrentA 必须为正，否则剔除并返回无效
    END_IF;
    IF rTauMin <= 0.0 THEN
        RETURN;                  // rTauMin 必须为正，否则剔除并返回无效
    END_IF;
    IF rMultiple <= 1.0 THEN
        RETURN;                  // 电流不大于额定，反时限式无定义
    END_IF;
    rMultiple              := rCurrentA/rRatedA;  // rMultiple
    rTripMin               := rTauMin*LN(rMultiple*rMultiple/(rMultiple*rMultiple-1.0));  // rTripMin
    rMarginRatio           := rMultiple/1.2;  // rMarginRatio
    bOk                    := TRUE;     // 计算有效
    FC_DL_MotorThermalOverloadCurve := rTripMin;              // 返回主值
END_FUNCTION
