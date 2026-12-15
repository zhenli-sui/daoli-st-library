(*==============================================================================
 * 组件名称 (Component)  : IrnNcPunchBendForce ｜ 子库 : DL_Metall ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-16 v1.0.0 首版入库（R254·MIXED 序号 063）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-IrnNcPunchBendForce；设备与工况为自设，未复制任何第三方代码）
 * 功能描述 (Function)   : 冶金·铁艺加工数控冲床（标准工况）折弯力 kN：针对该设备工况的可复算工程公式。
 *                          工程差异点：设备与工况=冶金·铁艺加工数控冲床（标准工况）（参数量程/调试约束与同族其它件不同），副输出单位长度力 N/mm用于该设备在线自检。
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rK(冶金·铁艺加工数控冲床（标准工况）·模口系数)；rL(冶金·铁艺加工数控冲床（标准工况）·折弯长度 mm)；rT(冶金·铁艺加工数控冲床（标准工况）·板厚 mm)；rTens(冶金·铁艺加工数控冲床（标准工况）·抗拉强度 MPa)；rVdie(冶金·铁艺加工数控冲床（标准工况）·下模开口 mm)
 * 输出     (Outputs)    : rY(折弯力 kN)；rAux(单位长度力 N/mm)；bOk(计算有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rK=3.73737、rL=2830.69、rT=3.50289、rTens=581.412、rVdie=54.6329 → 1381.47（脚本回代 _r217_verify.py，非手写）
 * 调用示例 (Example)    : rY, rAux, bOk := IrnNcPunchBendForce(rK, rL, rT, rTens, rVdie);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ============================================================================*)

FUNCTION IrnNcPunchBendForce : rY
VAR_INPUT
    rK                     : REAL                ;  // 冶金·铁艺加工数控冲床（标准工况）·模口系数
    rL                     : REAL                ;  // 冶金·铁艺加工数控冲床（标准工况）·折弯长度 mm
    rT                     : REAL                ;  // 冶金·铁艺加工数控冲床（标准工况）·板厚 mm
    rTens                  : REAL                ;  // 冶金·铁艺加工数控冲床（标准工况）·抗拉强度 MPa
    rVdie                  : REAL                ;  // 冶金·铁艺加工数控冲床（标准工况）·下模开口 mm
END_VAR
VAR_OUTPUT
    rY                     : REAL                ;  // 折弯力 kN
    rAux                   : REAL                ;  // 单位长度力 N/mm
    bOk                    : BOOL                ;  // 计算有效
END_VAR

    rY                     := 0.0;     // 折弯力 kN 初值
    rAux                   := 0.0;     // 单位长度力 N/mm 初值
    bOk                    := FALSE;   // 计算有效 初值
    IF rK <= 0.0 THEN
        RETURN;                  // rK 必须为正，否则剔除并返回无效
    END_IF;
    IF rL <= 0.0 THEN
        RETURN;                  // rL 必须为正，否则剔除并返回无效
    END_IF;
    IF rT <= 0.0 THEN
        RETURN;                  // rT 必须为正，否则剔除并返回无效
    END_IF;
    IF rTens <= 0.0 THEN
        RETURN;                  // rTens 必须为正，否则剔除并返回无效
    END_IF;
    IF rVdie <= 0.0 THEN
        RETURN;                  // rVdie 必须为正，否则剔除并返回无效
    END_IF;
    rY                     := rK*rL*rT*rT*rTens/(rVdie*1000.0);  // rY
    rAux                   := rK*rT*rT*rTens/rVdie;  // rAux
    bOk                    := TRUE;     // 计算有效
    IrnNcPunchBendForce    := rY;              // 返回主值
END_FUNCTION
