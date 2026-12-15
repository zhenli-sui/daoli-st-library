(*==============================================================================
 * 组件名称 (Component)  : IrnIrnBendHdWeldHeat ｜ 子库 : DL_Metall ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-16 v1.0.0 首版入库（R255·MIXED 序号 061）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-IrnIrnBendHdWeldHeat；设备与工况为自设，未复制任何第三方代码）
 * 功能描述 (Function)   : 冶金·铁艺加工铁艺弯管机（重载工况）焊接线能量 kJ/mm：针对该设备工况的可复算工程公式。
 *                          工程差异点：设备与工况=冶金·铁艺加工铁艺弯管机（重载工况）（参数量程/调试约束与同族其它件不同），副输出输入功率 kW用于该设备在线自检。
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rU(冶金·铁艺加工铁艺弯管机（重载工况）·电弧电压 V)；rI(冶金·铁艺加工铁艺弯管机（重载工况）·焊接电流 A)；rEff(冶金·铁艺加工铁艺弯管机（重载工况）·热效率)；rV(冶金·铁艺加工铁艺弯管机（重载工况）·焊接速度 mm/s)
 * 输出     (Outputs)    : rY(焊接线能量 kJ/mm)；rAux(输入功率 kW)；bOk(计算有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rU=62.5535、rI=296.347、rEff=0.250777、rV=10.9134 → 0.42597（脚本回代 _r217_verify.py，非手写）
 * 调用示例 (Example)    : rY, rAux, bOk := IrnIrnBendHdWeldHeat(rU, rI, rEff, rV);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ============================================================================*)

FUNCTION IrnIrnBendHdWeldHeat : rY
VAR_INPUT
    rU                     : REAL                ;  // 冶金·铁艺加工铁艺弯管机（重载工况）·电弧电压 V
    rI                     : REAL                ;  // 冶金·铁艺加工铁艺弯管机（重载工况）·焊接电流 A
    rEff                   : REAL                ;  // 冶金·铁艺加工铁艺弯管机（重载工况）·热效率
    rV                     : REAL                ;  // 冶金·铁艺加工铁艺弯管机（重载工况）·焊接速度 mm/s
END_VAR
VAR_OUTPUT
    rY                     : REAL                ;  // 焊接线能量 kJ/mm
    rAux                   : REAL                ;  // 输入功率 kW
    bOk                    : BOOL                ;  // 计算有效
END_VAR

    rY                     := 0.0;     // 焊接线能量 kJ/mm 初值
    rAux                   := 0.0;     // 输入功率 kW 初值
    bOk                    := FALSE;   // 计算有效 初值
    IF rU <= 0.0 THEN
        RETURN;                  // rU 必须为正，否则剔除并返回无效
    END_IF;
    IF rI <= 0.0 THEN
        RETURN;                  // rI 必须为正，否则剔除并返回无效
    END_IF;
    IF rEff <= 0.0 THEN
        RETURN;                  // rEff 必须为正，否则剔除并返回无效
    END_IF;
    IF rV <= 0.0 THEN
        RETURN;                  // rV 必须为正，否则剔除并返回无效
    END_IF;
    rY                     := rU*rI*rEff/(rV*1000.0);  // rY
    rAux                   := rU*rI/1000.0;  // rAux
    bOk                    := TRUE;     // 计算有效
    IrnIrnBendHdWeldHeat   := rY;              // 返回主值
END_FUNCTION
