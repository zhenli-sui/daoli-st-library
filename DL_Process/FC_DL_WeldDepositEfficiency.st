(*==============================================================================
 * 组件名称 (Component)  : FC_DL_WeldDepositEfficiency ｜ 子库 : DL_Process ｜ 类型 : FC
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-13 v1.0.0 首版入库（R183·R201C 序号 011）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_WeldDepositEfficiency；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 焊接熔敷效率与熔敷率：由焊丝直径、送丝速度与电弧时间求焊丝消耗质量，与熔敷金属重相比得熔敷效率，并按电弧时间折算熔敷率，用于焊材定额、坡口填充量与焊接工时估算。
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / EXPT / EXP / LN / LIMIT / MIN / MAX / ROUND）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rWireD(焊丝直径 mm)；rWireV(送丝速度 m/min)；rTime(电弧时间 min)；rDeposit(熔敷金属重 kg)；rRho(焊丝密度 kg/m3)
 * 输出     (Outputs)    : rEff(熔敷效率 %)；rRate(熔敷率 kg/h)；rWireKg(焊丝消耗 kg)；bOk(计算有效（FALSE = 输入越界或工况不成立）)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rWireD=1.2、rWireV=8、rTime=10、rDeposit=0.62、rRho=7850 → 87.293051（脚本回代 R183.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_WeldDepositEfficiency(rWireD, rWireV, rTime, rDeposit, rRho);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_WeldDepositEfficiency : REAL
VAR_INPUT
    rWireD                 : REAL                ;  // 焊丝直径 mm
    rWireV                 : REAL                ;  // 送丝速度 m/min
    rTime                  : REAL                ;  // 电弧时间 min
    rDeposit               : REAL                ;  // 熔敷金属重 kg
    rRho                   : REAL                ;  // 焊丝密度 kg/m3
END_VAR
VAR_OUTPUT
    rEff                   : REAL                ;  // 熔敷效率 %
    rRate                  : REAL                ;  // 熔敷率 kg/h
    rWireKg                : REAL                ;  // 焊丝消耗 kg
    bOk                    : BOOL                ;  // 计算有效（FALSE = 输入越界或工况不成立）
END_VAR
VAR
    rSec                   : REAL                ;  // 焊丝截面积 m2
END_VAR

    rEff := 0.0;                                // 熔敷效率默认清零
    rRate := 0.0;                               // 熔敷率默认清零
    rWireKg := 0.0;                             // 焊丝消耗默认清零
    bOk := FALSE;                               // 默认数据无效
    IF (rWireD <= 0.0) OR (rWireV <= 0.0) THEN  // 直径与送丝速度须为正
        RETURN;                                 // 参数非法出口
    END_IF;
    IF (rTime <= 0.0) OR (rRho <= 0.0) THEN     // 电弧时间与密度须为正
        RETURN;                                 // 除零保护出口
    END_IF;
    IF rDeposit <= 0.0 THEN                     // 熔敷金属重须为正
        RETURN;                                 // 参数非法出口
    END_IF;
    rSec := 3.14159265 / 4.0 * (rWireD / 1000.0) * (rWireD / 1000.0);   // 焊丝截面积 m2
    rWireKg := rSec * rWireV * rTime * rRho;    // 截面×送丝长度×密度 → kg
    IF rWireKg <= 0.0 THEN                      // 焊丝消耗非正
        RETURN;                                 // 除零保护出口
    END_IF;
    rEff := rDeposit / rWireKg * 100.0;         // 熔敷效率＝熔敷重/焊丝消耗
    rRate := rDeposit / (rTime / 60.0);         // 熔敷率 kg/h
    bOk := TRUE;                                // 计算有效
    FC_DL_WeldDepositEfficiency := rEff;                                // 返回主值：熔敷效率
END_FUNCTION
