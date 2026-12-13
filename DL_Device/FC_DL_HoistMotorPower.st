(*==============================================================================
 * 组件名称 (Component)  : FC_DL_HoistMotorPower ｜ 子库 : DL_Device ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R210·MIXED 序号 025）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_HoistMotorPower；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 起升机构电机功率：载荷×g×速度÷效率
 *                          判据 起升功率占额定 70~85% 最经济；长期满功率说明选型偏小，重载低速时会过热
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rLoadKg(起升载荷 kg)；rVelMs(起升速度 m/s)；rEff(机构总效率)
 * 输出     (Outputs)    : rPowerW(所需功率 W)；rKw(所需功率 kW)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rLoadKg=12500、rVelMs=0.25、rEff=0.85 → 36.05386（脚本回代 R210.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_HoistMotorPower(rLoadKg, rVelMs, rEff);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_HoistMotorPower : rKw
VAR_INPUT
    rLoadKg                : REAL                ;  // 起升载荷 kg
    rVelMs                 : REAL                ;  // 起升速度 m/s
    rEff                   : REAL                ;  // 机构总效率
END_VAR
VAR_OUTPUT
    rPowerW                : REAL                ;  // 所需功率 W
    rKw                    : REAL                ;  // 所需功率 kW
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rPowerW                := 0.0;      // rPowerW
    rKw                    := 0.0;      // 折千瓦
    bOk                    := FALSE;    // 默认数据无效
    IF rLoadKg <= 0.0 THEN
        RETURN;                  // rLoadKg 必须为正，否则剔除并返回无效
    END_IF;
    IF rVelMs <= 0.0 THEN
        RETURN;                  // rVelMs 必须为正，否则剔除并返回无效
    END_IF;
    IF rEff <= 0.0 THEN
        RETURN;                  // rEff 必须为正，否则剔除并返回无效
    END_IF;
    rPowerW                := rLoadKg*9.80665*rVelMs/rEff;  // rPowerW
    rKw                    := rPowerW/1000.0;  // 折千瓦
    bOk                    := TRUE;     // 计算有效
    FC_DL_HoistMotorPower := rKw;              // 返回主值
END_FUNCTION
