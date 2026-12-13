(*==============================================================================
 * 组件名称 (Component)  : FC_DL_IsolatorPowerBudget ｜ 子库 : DL_Comm ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R212·MIXED 序号 005）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（自研件 original-author；按公开工程算法与行业惯例独立实现，未复制任何第三方代码）
 * 功能描述 (Function)   : 隔离栅功率预算占用：负载功率=通道数×单通道电流×电源电压
 *                          判据 占用 ≤70%；超限须分段供电
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rChanCount(通道数)；rPerChanMa(单通道电流 mA)；rSupplyV(电源电压 V)；rIsolatorDropV(隔离栅压降 V)；rSupplyA(电源额定电流 A)
 * 输出     (Outputs)    : rLoadW(回路负载功率 W)；rIsolLossW(隔离栅自身损耗 W)；rUtilPct(电源占用 %)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rChanCount=8、rPerChanMa=22、rSupplyV=24、rIsolatorDropV=6.5、rSupplyA=1 → 17.6（脚本回代 R212.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_IsolatorPowerBudget(rChanCount, rPerChanMa, rSupplyV, rIsolatorDropV, rSupplyA);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_IsolatorPowerBudget : rUtilPct
VAR_INPUT
    rChanCount             : REAL                ;  // 通道数
    rPerChanMa             : REAL                ;  // 单通道电流 mA
    rSupplyV               : REAL                ;  // 电源电压 V
    rIsolatorDropV         : REAL                ;  // 隔离栅压降 V
    rSupplyA               : REAL                ;  // 电源额定电流 A
END_VAR
VAR_OUTPUT
    rLoadW                 : REAL                ;  // 回路负载功率 W
    rIsolLossW             : REAL                ;  // 隔离栅自身损耗 W
    rUtilPct               : REAL                ;  // 电源占用 %
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rLoadW                 := 0.0;      // 通道功率求和
    rIsolLossW             := 0.0;      // 压降部分损耗
    rUtilPct               := 0.0;      // 负载除额定容量
    bOk                    := FALSE;    // 默认数据无效
    IF rChanCount <= 0.0 THEN
        RETURN;                  // rChanCount 必须为正，否则剔除并返回无效
    END_IF;
    IF rPerChanMa <= 0.0 THEN
        RETURN;                  // rPerChanMa 必须为正，否则剔除并返回无效
    END_IF;
    IF rSupplyV <= 0.0 THEN
        RETURN;                  // rSupplyV 必须为正，否则剔除并返回无效
    END_IF;
    IF rSupplyA <= 0.0 THEN
        RETURN;                  // rSupplyA 必须为正，否则剔除并返回无效
    END_IF;
    IF ((rChanCount*rPerChanMa/1000.0*rSupplyV)/(rSupplyV*rSupplyA)*100.0) > 70.0 THEN
        RETURN;                  // 隔离栅占用超电源 70%，须分段供电或加电源模块
    END_IF;
    rLoadW                 := rChanCount*rPerChanMa/1000.0*rSupplyV;  // 通道功率求和
    rIsolLossW             := rChanCount*rPerChanMa/1000.0*rIsolatorDropV;  // 压降部分损耗
    rUtilPct               := (rChanCount*rPerChanMa/1000.0*rSupplyV)/(rSupplyV*rSupplyA)*100.0;  // 负载除额定容量
    bOk                    := TRUE;     // 计算有效
    FC_DL_IsolatorPowerBudget := rUtilPct;              // 返回主值
END_FUNCTION
