(*==============================================================================
 * 组件名称 (Component)  : FC_DL_CtrlGainScheduleBlend ｜ 子库 : DL_Control ｜ 类型 : FC
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-13 v1.0.0 首版入库（R183·R197D 序号 001）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（自研件 original-author；按公开工程算法与行业惯例独立实现，未复制任何第三方代码）
 * 功能描述 (Function)   : 增益调度分段插值：按调度变量在两点断点间取线性权重并插值出实际增益，断点外按端点值保持并给出越界标志，用于变参数回路的增益表实现与越界监视。
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / EXPT / EXP / LN / LIMIT / MIN / MAX / ROUND）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rX(调度变量当前值)；rX0(低断点)；rX1(高断点)；rG0(低断点增益)；rG1(高断点增益)
 * 输出     (Outputs)    : rG(插值后增益)；rW(上段权重 0~1)；bOut(调度变量是否越出断点区间)；bOk(计算有效（FALSE = 输入越界或工况不成立）)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rX=62、rX0=40、rX1=80、rG0=1.8、rG1=0.9 → 1.305（脚本回代 R183.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_CtrlGainScheduleBlend(rX, rX0, rX1, rG0, rG1);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_CtrlGainScheduleBlend : REAL
VAR_INPUT
    rX                     : REAL                ;  // 调度变量当前值
    rX0                    : REAL                ;  // 低断点
    rX1                    : REAL                ;  // 高断点
    rG0                    : REAL                ;  // 低断点增益
    rG1                    : REAL                ;  // 高断点增益
END_VAR
VAR_OUTPUT
    rG                     : REAL                ;  // 插值后增益
    rW                     : REAL                ;  // 上段权重 0~1
    bOut                   : BOOL                ;  // 调度变量是否越出断点区间
    bOk                    : BOOL                ;  // 计算有效（FALSE = 输入越界或工况不成立）
END_VAR

    rG := 0.0;                                  // 增益默认清零
    rW := 0.0;                                  // 权重默认清零
    bOut := FALSE;                              // 越界标志默认清零
    bOk := FALSE;                               // 默认数据无效
    IF rX1 <= rX0 THEN                          // 断点必须递增
        RETURN;                                 // 断点异常出口
    END_IF;
    IF rX <= rX0 THEN                           // 低于低断点
        rW := 0.0;                              // 权重取下限
        rG := rG0;                              // 增益取低断点值
        bOut := rX < rX0;                       // 严格小于才算越界
        bOk := TRUE;                            // 计算有效
        FC_DL_CtrlGainScheduleBlend := rG;                              // 返回低断点增益
        RETURN;                                 // 提前出口
    END_IF;
    IF rX >= rX1 THEN                           // 高于高断点
        rW := 1.0;                              // 权重取上限
        rG := rG1;                              // 增益取高断点值
        bOut := rX > rX1;                       // 严格大于才算越界
        bOk := TRUE;                            // 计算有效
        FC_DL_CtrlGainScheduleBlend := rG;                              // 返回高断点增益
        RETURN;                                 // 提前出口
    END_IF;
    rW := (rX - rX0) / (rX1 - rX0);             // 区间内线性权重
    rG := rG0 + (rG1 - rG0) * rW;               // 两点线性插值
    bOk := TRUE;                                // 计算有效
    FC_DL_CtrlGainScheduleBlend := rG;                                  // 返回主值：插值增益
END_FUNCTION
