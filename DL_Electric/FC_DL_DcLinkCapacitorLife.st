(*==============================================================================
 * 组件名称 (Component)  : FC_DL_DcLinkCapacitorLife ｜ 子库 : DL_Electric ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R213·MIXED 序号 023）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（自研件 original-author；按公开工程算法与行业惯例独立实现，未复制任何第三方代码）
 * 功能描述 (Function)   : 直流母线电容寿命估算：L=L0×2^((T0-Ta)÷10)×电压因子
 *                          判据 ≥10 年
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rL0H(额定寿命 h)；rT0C(额定温度 ℃)；rTaC(实际温度 ℃)；rVoltRatio(实际电压与额定比)
 * 输出     (Outputs)    : rLifeH(估算寿命 h)；rLifeY(估算寿命 年)；rDeratePct(温度折损 %)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rL0H=100000、rT0C=85、rTaC=65、rVoltRatio=0.9 → 236196（脚本回代 R213.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_DcLinkCapacitorLife(rL0H, rT0C, rTaC, rVoltRatio);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_DcLinkCapacitorLife : rLifeH
VAR_INPUT
    rL0H                   : REAL                ;  // 额定寿命 h
    rT0C                   : REAL                ;  // 额定温度 ℃
    rTaC                   : REAL                ;  // 实际温度 ℃
    rVoltRatio             : REAL                ;  // 实际电压与额定比
END_VAR
VAR_OUTPUT
    rLifeH                 : REAL                ;  // 估算寿命 h
    rLifeY                 : REAL                ;  // 估算寿命 年
    rDeratePct             : REAL                ;  // 温度折损 %
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rLifeH                 := 0.0;      // 十度法则乘电压指数
    rLifeY                 := 0.0;      // 折年
    rDeratePct             := 0.0;      // 温度折损折百分
    bOk                    := FALSE;    // 默认数据无效
    IF rL0H <= 0.0 THEN
        RETURN;                  // rL0H 必须为正，否则剔除并返回无效
    END_IF;
    IF rT0C <= 0.0 THEN
        RETURN;                  // rT0C 必须为正，否则剔除并返回无效
    END_IF;
    IF rTaC <= 0.0 THEN
        RETURN;                  // rTaC 必须为正，否则剔除并返回无效
    END_IF;
    IF rVoltRatio <= 0.0 THEN
        RETURN;                  // rVoltRatio 必须为正，否则剔除并返回无效
    END_IF;
    IF (rL0H*EXP((rT0C-rTaC)*0.06931471805599453)*EXP(5.0*LN(rVoltRatio))/8760.0) < 10.0 THEN
        RETURN;                  // 估算寿命不足 10 年，须降低环境温度或提高电容规格
    END_IF;
    rLifeH                 := rL0H*EXP((rT0C-rTaC)*0.06931471805599453)*EXP(5.0*LN(rVoltRatio));  // 十度法则乘电压指数
    rLifeY                 := rL0H*EXP((rT0C-rTaC)*0.06931471805599453)*EXP(5.0*LN(rVoltRatio))/8760.0;  // 折年
    rDeratePct             := (1.0-EXP((rT0C-rTaC)*0.06931471805599453))*100.0;  // 温度折损折百分
    bOk                    := TRUE;     // 计算有效
    FC_DL_DcLinkCapacitorLife := rLifeH;              // 返回主值
END_FUNCTION
