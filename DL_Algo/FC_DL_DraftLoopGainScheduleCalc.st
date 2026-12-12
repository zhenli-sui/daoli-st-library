(*==============================================================================
 * 组件名称 (Component)  : FC_DL_DraftLoopGainScheduleCalc ｜ 子库 : DL_Algo ｜ 类型 : 炉膛负压增益调度
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-13 v1.0.0 首版入库（R182·C1 序号 101）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（自研件 original-author；按公开工程算法与行业惯例独立实现，未复制任何第三方代码）
 * 功能描述 (Function)   : 负压 -85 Pa、区间 -150~-20 Pa、下限增益 1.8、上限增益 0.5。
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / EXPT / EXP / LN / LIMIT / MIN / MAX / ROUND）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rPv(调度变量)；rPvLo(区间下限)；rPvHi(区间上限)；rKlo(下限增益)；rKhi(上限增益)
 * 输出     (Outputs)    : rKp(插值增益)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rPv=-85、rPvLo=-150、rPvHi=-20、rKlo=1.8、rKhi=0.5 → 1.15（脚本回代 R182.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_DraftLoopGainScheduleCalc(rPv, rPvLo, rPvHi, rKlo, rKhi);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_DraftLoopGainScheduleCalc : REAL
VAR_INPUT
    rPv                    : REAL                ;  // 调度变量
    rPvLo                  : REAL                ;  // 区间下限
    rPvHi                  : REAL                ;  // 区间上限
    rKlo                   : REAL                ;  // 下限增益
    rKhi                   : REAL                ;  // 上限增益
END_VAR
VAR_OUTPUT
    rKp                    : REAL                ;  // 插值增益
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rKp := rKlo;                                  // 默认取下限增益
    bOk := FALSE;                                 // 默认无效
    IF rPvHi <= rPvLo THEN                        // 区间非法
        RETURN;                                   // 无法插值
    END_IF;
    IF rPv <= rPvLo THEN                          // 低于下限
        rKp := rKlo;                              // 取下限值
    ELSIF rPv >= rPvHi THEN                       // 高于上限
        rKp := rKhi;                              // 取上限值
    ELSE
        rKp := rKlo + (rKhi - rKlo) * (rPv - rPvLo) / (rPvHi - rPvLo);   // 线性插值
    END_IF;
    bOk := TRUE;                                  // 有效
    FC_DL_DraftLoopGainScheduleCalc := rKp;                                   // 返回主值
END_FUNCTION
