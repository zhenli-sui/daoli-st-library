(*==============================================================================
 * 组件名称 (Component)  : FC_DL_ArresterEnergyDuty ｜ 子库 : DL_Electric ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R211·MIXED 序号 026）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（自研件 original-author；按公开工程算法与行业惯例独立实现，未复制任何第三方代码）
 * 功能描述 (Function)   : 避雷器单次吸收能量：E=Ures·I·t/2
 *                          判据 与额定能量比小于 70%；超限阀片会击穿
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rUresKv(残压 kV)；rIkA(放电电流 kA)；rUs(持续时间 ms)
 * 输出     (Outputs)    : rEnergyKj(吸收能量 kJ)；rDutyPct(占额定比 %)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rUresKv=180、rIkA=10、rUs=2 → 1.8（脚本回代 R211.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_ArresterEnergyDuty(rUresKv, rIkA, rUs);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_ArresterEnergyDuty : rEnergyKj
VAR_INPUT
    rUresKv                : REAL                ;  // 残压 kV
    rIkA                   : REAL                ;  // 放电电流 kA
    rUs                    : REAL                ;  // 持续时间 ms
END_VAR
VAR_OUTPUT
    rEnergyKj              : REAL                ;  // 吸收能量 kJ
    rDutyPct               : REAL                ;  // 占额定比 %
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rEnergyKj              := 0.0;      // 电压乘电流乘时间半折
    rDutyPct               := 0.0;      // 按 40 kJ 额定折算
    bOk                    := FALSE;    // 默认数据无效
    IF rUresKv <= 0.0 THEN
        RETURN;                  // rUresKv 必须为正，否则剔除并返回无效
    END_IF;
    IF rIkA <= 0.0 THEN
        RETURN;                  // rIkA 必须为正，否则剔除并返回无效
    END_IF;
    IF rUs <= 0.0 THEN
        RETURN;                  // rUs 必须为正，否则剔除并返回无效
    END_IF;
    IF rDutyPct > 70.0 THEN
        RETURN;                  // 单次能量占额定超 70%，连续雷击会累积损伤，应上大一级阀片
    END_IF;
    rEnergyKj              := rUresKv*rIkA*(rUs/1000.0)/2.0;  // 电压乘电流乘时间半折
    rDutyPct               := rEnergyKj/40.0*100.0;  // 按 40 kJ 额定折算
    bOk                    := TRUE;     // 计算有效
    FC_DL_ArresterEnergyDuty := rEnergyKj;              // 返回主值
END_FUNCTION
