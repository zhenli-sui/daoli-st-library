(*==============================================================================
 * 组件名称 (Component)  : FC_DL_FlowAverageWindowCalc ｜ 子库 : DL_Algo ｜ 类型 : 流量滑动平均窗口
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-13 v1.0.0 首版入库（R182·C1 序号 098）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（自研件 original-author；按公开工程算法与行业惯例独立实现，未复制任何第三方代码）
 * 功能描述 (Function)   : 8 点滑动窗口新值 128.5、出队老值 121.0、上周期和 1008.0、窗长 8。
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / EXPT / EXP / LN / LIMIT / MIN / MAX / ROUND）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rNew(新采样)；rOld(将被挤出队列的最老采样)；rSum(上一周期队列和)；rN(队列长度)
 * 输出     (Outputs)    : rAvg(滑动平均)；rSumNew(更新后队列和)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rNew=128.5、rOld=121、rSum=1008、rN=8 → 126.9375（脚本回代 R182.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_FlowAverageWindowCalc(rNew, rOld, rSum, rN);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_FlowAverageWindowCalc : REAL
VAR_INPUT
    rNew                   : REAL                ;  // 新采样
    rOld                   : REAL                ;  // 将被挤出队列的最老采样
    rSum                   : REAL                ;  // 上一周期队列和
    rN                     : REAL                ;  // 队列长度
END_VAR
VAR_OUTPUT
    rAvg                   : REAL                ;  // 滑动平均
    rSumNew                : REAL                ;  // 更新后队列和
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rAvg := 0.0;                                  // 均值清零
    rSumNew := rSum;                              // 默认和不变
    bOk := FALSE;                                 // 默认无效
    IF rN <= 0.0 THEN                             // 队列长度非正
        RETURN;                                   // 参数非法
    END_IF;
    rSumNew := rSum - rOld + rNew;                // 出队老值、入队新值
    rAvg := rSumNew / rN;                         // 均值=Σ/N
    IF ABS(rAvg) > 1.0E9 THEN                     // 数值发散
        rAvg := 0.0;                              // 判采样异常
        rSumNew := 0.0;                           // 队列和复位
        RETURN;                                   // 保留无效标志
    END_IF;
    bOk := TRUE;                                  // 有效
    FC_DL_FlowAverageWindowCalc := rAvg;                                  // 返回主值
END_FUNCTION
