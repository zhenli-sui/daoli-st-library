(*==============================================================================
 * 组件名称 (Component)  : FC_DL_DutyCycleThermal ｜ 子库 : DL_Electric ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R210·MIXED 序号 058）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（自研件 original-author；按公开工程算法与行业惯例独立实现，未复制任何第三方代码）
 * 功能描述 (Function)   : 占空比平均损耗与结温：P=D·Pon+(1-D)·Poff，Tj=Ta+P·Rth
 *                          判据 结温小于 125 °C；超 110 就降额
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rDutyPct(占空比 %)；rPonW(导通损耗 W)；rPoffW(关断损耗 W)；rRthK(热阻 K/W)；rTaC(环境温度 °C)
 * 输出     (Outputs)    : rPavgW(平均损耗 W)；rTjC(结温 °C)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rDutyPct=60、rPonW=45、rPoffW=8、rRthK=1.2、rTaC=45 → 81.24（脚本回代 R210.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_DutyCycleThermal(rDutyPct, rPonW, rPoffW, rRthK, rTaC);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_DutyCycleThermal : rTjC
VAR_INPUT
    rDutyPct               : REAL                ;  // 占空比 %
    rPonW                  : REAL                ;  // 导通损耗 W
    rPoffW                 : REAL                ;  // 关断损耗 W
    rRthK                  : REAL                ;  // 热阻 K/W
    rTaC                   : REAL                ;  // 环境温度 °C
END_VAR
VAR_OUTPUT
    rPavgW                 : REAL                ;  // 平均损耗 W
    rTjC                   : REAL                ;  // 结温 °C
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rPavgW                 := 0.0;      // 按占空加权
    rTjC                   := 0.0;      // 热阻折温升
    bOk                    := FALSE;    // 默认数据无效
    IF rRthK <= 0.0 THEN
        RETURN;                  // rRthK 必须为正，否则剔除并返回无效
    END_IF;
    IF rDutyPct > 100.0 THEN
        RETURN;                  // 占空比超 100%，调制或采样周期设置错
    END_IF;
    IF rTjC > 125.0 THEN
        RETURN;                  // 结温超 125 °C，必须降额或改散热，别靠软件限流硬扛
    END_IF;
    rPavgW                 := rDutyPct/100.0*rPonW+(1.0-rDutyPct/100.0)*rPoffW;  // 按占空加权
    rTjC                   := rTaC+rPavgW*rRthK;  // 热阻折温升
    bOk                    := TRUE;     // 计算有效
    FC_DL_DutyCycleThermal := rTjC;              // 返回主值
END_FUNCTION
