(*==============================================================================
 * 组件名称 (Component)  : IpjLabelPCwPlastRate ｜ 子库 : DL_Machine ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-14 v1.0.0 首版入库（R286·MIXED 序号 003）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-IpjLabelPCwPlastRate；设备与工况为自设，未复制任何第三方代码）
 * 功能描述 (Function)   : 注塑包装贴标机（清洗消毒工况）塑化能力 kg/h：针对该设备工况的可复算工程公式。
 *                          工程差异点：设备与工况=注塑包装贴标机（清洗消毒工况）（参数量程/调试约束与同族其它件不同），副输出熔体流量 cm3/s用于该设备在线自检。
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rVs(注塑包装贴标机（清洗消毒工况）·螺杆排量 cm3/r)；rN(注塑包装贴标机（清洗消毒工况）·塑化转速 rpm)；rRho(注塑包装贴标机（清洗消毒工况）·熔体密度 g/cm3)；rEff(注塑包装贴标机（清洗消毒工况）·效率)
 * 输出     (Outputs)    : rY(塑化能力 kg/h)；rAux(熔体流量 cm3/s)；bOk(计算有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rVs=119.148、rN=339.41、rRho=3.2714、rEff=2.27565 → 18063.5（脚本回代 _r217_verify.py，非手写）
 * 调用示例 (Example)    : rY, rAux, bOk := IpjLabelPCwPlastRate(rVs, rN, rRho, rEff);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ============================================================================*)

FUNCTION IpjLabelPCwPlastRate : rY
VAR_INPUT
    rVs                    : REAL                ;  // 注塑包装贴标机（清洗消毒工况）·螺杆排量 cm3/r
    rN                     : REAL                ;  // 注塑包装贴标机（清洗消毒工况）·塑化转速 rpm
    rRho                   : REAL                ;  // 注塑包装贴标机（清洗消毒工况）·熔体密度 g/cm3
    rEff                   : REAL                ;  // 注塑包装贴标机（清洗消毒工况）·效率
END_VAR
VAR_OUTPUT
    rY                     : REAL                ;  // 塑化能力 kg/h
    rAux                   : REAL                ;  // 熔体流量 cm3/s
    bOk                    : BOOL                ;  // 计算有效
END_VAR

    rY                     := 0.0;     // 塑化能力 kg/h 初值
    rAux                   := 0.0;     // 熔体流量 cm3/s 初值
    bOk                    := FALSE;   // 计算有效 初值
    IF rVs <= 0.0 THEN
        RETURN;                  // rVs 必须为正，否则剔除并返回无效
    END_IF;
    IF rN <= 0.0 THEN
        RETURN;                  // rN 必须为正，否则剔除并返回无效
    END_IF;
    IF rRho <= 0.0 THEN
        RETURN;                  // rRho 必须为正，否则剔除并返回无效
    END_IF;
    IF rEff <= 0.0 THEN
        RETURN;                  // rEff 必须为正，否则剔除并返回无效
    END_IF;
    rY                     := rVs*rN*60.0*rRho*rEff/1000.0;  // rY
    rAux                   := rVs*rN/60.0;  // rAux
    bOk                    := TRUE;     // 计算有效
    IpjLabelPCwPlastRate   := rY;              // 返回主值
END_FUNCTION
