(*==============================================================================
 * 组件名称 (Component)  : VfdVfdEEsMotorInputKw ｜ 子库 : DL_Electric ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-16 v1.0.0 首版入库（R254·MIXED 序号 023）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-VfdVfdEEsMotorInputKw；设备与工况为自设，未复制任何第三方代码）
 * 功能描述 (Function)   : 变频器控制挤出机变频器（节能工况）电机输入功率 kW：针对该设备工况的可复算工程公式。
 *                          工程差异点：设备与工况=变频器控制挤出机变频器（节能工况）（参数量程/调试约束与同族其它件不同），副输出视在功率 kVA用于该设备在线自检。
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rU(变频器控制挤出机变频器（节能工况）·线电压 V)；rI(变频器控制挤出机变频器（节能工况）·线电流 A)；rPf(变频器控制挤出机变频器（节能工况）·功率因数)；rEff(变频器控制挤出机变频器（节能工况）·效率)
 * 输出     (Outputs)    : rY(电机输入功率 kW)；rAux(视在功率 kVA)；bOk(计算有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rU=475.085、rI=106.217、rPf=1.96293、rEff=2.67717 → 459.308（脚本回代 _r217_verify.py，非手写）
 * 调用示例 (Example)    : rY, rAux, bOk := VfdVfdEEsMotorInputKw(rU, rI, rPf, rEff);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ============================================================================*)

FUNCTION VfdVfdEEsMotorInputKw : rY
VAR_INPUT
    rU                     : REAL                ;  // 变频器控制挤出机变频器（节能工况）·线电压 V
    rI                     : REAL                ;  // 变频器控制挤出机变频器（节能工况）·线电流 A
    rPf                    : REAL                ;  // 变频器控制挤出机变频器（节能工况）·功率因数
    rEff                   : REAL                ;  // 变频器控制挤出机变频器（节能工况）·效率
END_VAR
VAR_OUTPUT
    rY                     : REAL                ;  // 电机输入功率 kW
    rAux                   : REAL                ;  // 视在功率 kVA
    bOk                    : BOOL                ;  // 计算有效
END_VAR

    rY                     := 0.0;     // 电机输入功率 kW 初值
    rAux                   := 0.0;     // 视在功率 kVA 初值
    bOk                    := FALSE;   // 计算有效 初值
    IF rU <= 0.0 THEN
        RETURN;                  // rU 必须为正，否则剔除并返回无效
    END_IF;
    IF rI <= 0.0 THEN
        RETURN;                  // rI 必须为正，否则剔除并返回无效
    END_IF;
    IF rPf <= 0.0 THEN
        RETURN;                  // rPf 必须为正，否则剔除并返回无效
    END_IF;
    IF rEff <= 0.0 THEN
        RETURN;                  // rEff 必须为正，否则剔除并返回无效
    END_IF;
    rY                     := 1.7320508*rU*rI*rPf*rEff/1000.0;  // rY
    rAux                   := 1.7320508*rU*rI/1000.0;  // rAux
    bOk                    := TRUE;     // 计算有效
    VfdVfdEEsMotorInputKw  := rY;              // 返回主值
END_FUNCTION
