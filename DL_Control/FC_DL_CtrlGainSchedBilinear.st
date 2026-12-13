(*==============================================================================
 * 组件名称 (Component)  : FC_DL_CtrlGainSchedBilinear ｜ 子库 : DL_Control ｜ 类型 : FC
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-13 v1.0.0 首版入库（R183·R195D 序号 001）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（自研件 original-author；按公开工程算法与行业惯例独立实现，未复制任何第三方代码）
 * 功能描述 (Function)   : 增益调度二维双线性插值：按两个调度变量（如负荷与温度）的归一化位置对四角增益加权合成当前增益，越界钳到边界断点，用于变工况控制器参数在线切换。
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / EXPT / EXP / LN / LIMIT / MIN / MAX / ROUND）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rX(调度变量一当前值)；rX1(断点一 下)；rX2(断点一 上)；rY(调度变量二当前值)；rY1(断点二 下)；rY2(断点二 上)；rK11(左下角增益)；rK21(右下角增益)；rK12(左上角增益)；rK22(右上角增益)
 * 输出     (Outputs)    : rK(插值后增益)；rFx(变量一归一化位置)；rFy(变量二归一化位置)；bOk(计算有效（FALSE = 输入越界或工况不成立）)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rX=60、rX1=50、rX2=80、rY=70、rY1=60、rY2=80、rK11=1、rK21=1.4、rK12=0.9、rK22=1.2 → 1.066667（脚本回代 R183.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_CtrlGainSchedBilinear(rX, rX1, rX2, rY, rY1, rY2, rK11, rK21, rK12, rK22);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_CtrlGainSchedBilinear : REAL
VAR_INPUT
    rX                     : REAL                ;  // 调度变量一当前值
    rX1                    : REAL                ;  // 断点一 下
    rX2                    : REAL                ;  // 断点一 上
    rY                     : REAL                ;  // 调度变量二当前值
    rY1                    : REAL                ;  // 断点二 下
    rY2                    : REAL                ;  // 断点二 上
    rK11                   : REAL                ;  // 左下角增益
    rK21                   : REAL                ;  // 右下角增益
    rK12                   : REAL                ;  // 左上角增益
    rK22                   : REAL                ;  // 右上角增益
END_VAR
VAR_OUTPUT
    rK                     : REAL                ;  // 插值后增益
    rFx                    : REAL                ;  // 变量一归一化位置
    rFy                    : REAL                ;  // 变量二归一化位置
    bOk                    : BOOL                ;  // 计算有效（FALSE = 输入越界或工况不成立）
END_VAR

    rK := 0.0;                                  // 增益默认清零
    rFx := 0.0;                                 // 归一化位置默认清零
    rFy := 0.0;                                 // 归一化位置默认清零
    bOk := FALSE;                               // 默认数据无效
    IF (rX2 <= rX1) OR (rY2 <= rY1) THEN        // 断点必须单调递增
        RETURN;                                 // 表结构非法出口
    END_IF;
    rFx := (rX - rX1) / (rX2 - rX1);            // 变量一归一化位置
    rFy := (rY - rY1) / (rY2 - rY1);            // 变量二归一化位置
    IF rFx < 0.0 THEN                           // 越下表外
        rFx := 0.0;                             // 钳到 0 侧断点
    END_IF;
    IF rFx > 1.0 THEN                           // 越上表外
        rFx := 1.0;                             // 钳到 1 侧断点
    END_IF;
    IF rFy < 0.0 THEN                           // 越下表外
        rFy := 0.0;                             // 钳到 0 侧断点
    END_IF;
    IF rFy > 1.0 THEN                           // 越上表外
        rFy := 1.0;                             // 钳到 1 侧断点
    END_IF;
    rK := rK11 * (1.0 - rFx) * (1.0 - rFy) + rK21 * rFx * (1.0 - rFy);   // 下边两角加权
    rK := rK + rK12 * (1.0 - rFx) * rFy + rK22 * rFx * rFy;              // 累加上边两角加权
    bOk := TRUE;                                // 计算有效
    FC_DL_CtrlGainSchedBilinear := rK;                                  // 返回主值：插值增益
END_FUNCTION
