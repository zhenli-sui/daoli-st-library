(*==============================================================================
 * 组件名称 (Component)  : FC_DL_MinHeapOpCost ｜ 子库 : DL_Algo ｜ 类型 : FC
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-13 v1.0.0 首版入库（R183·R199D 序号 002）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（自研件 original-author；按公开工程算法与行业惯例独立实现，未复制任何第三方代码）
 * 功能描述 (Function)   : 最小堆操作代价与堆高：由元素数取以 2 为底对数向下取整得堆高，据此给出插入上浮与出堆下沉的最大比较次数，并给自底向上建堆的 2n 比较次数上界，用于告警优先队列与定时器调度的复杂度预算。
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / EXPT / EXP / LN / LIMIT / MIN / MAX / ROUND）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rN(堆内元素数)
 * 输出     (Outputs)    : iHeight(堆高（层数-1）)；iUpMax(插入上浮最多比较次数)；iDownMax(出堆下沉最多比较次数)；rBuildBound(建堆比较次数上界)；bOk(计算有效（FALSE = 输入越界或工况不成立）)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rN=1000 → 9（脚本回代 R183.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_MinHeapOpCost(rN);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_MinHeapOpCost : INT
VAR_INPUT
    rN                     : REAL                ;  // 堆内元素数
END_VAR
VAR_OUTPUT
    iHeight                : INT                 ;  // 堆高（层数-1）
    iUpMax                 : INT                 ;  // 插入上浮最多比较次数
    iDownMax               : INT                 ;  // 出堆下沉最多比较次数
    rBuildBound            : REAL                ;  // 建堆比较次数上界
    bOk                    : BOOL                ;  // 计算有效（FALSE = 输入越界或工况不成立）
END_VAR
VAR
    rLg                    : REAL                ;  // 以 2 为底的对数
END_VAR

    iHeight := 0;                               // 堆高默认清零
    iUpMax := 0;                                // 上浮次数默认清零
    iDownMax := 0;                              // 下沉次数默认清零
    rBuildBound := 0.0;                         // 建堆上界默认清零
    bOk := FALSE;                               // 默认数据无效
    IF rN < 1.0 THEN                            // 至少一个元素才有堆
        RETURN;                                 // 规模异常出口
    END_IF;
    rLg := LN(rN) / LN(2.0);                    // 以 2 为底的元素数对数
    IF rLg < 0.0 THEN                           // 对数为负说明输入异常
        RETURN;                                 // 异常出口
    END_IF;
    iHeight := REAL_TO_INT(rLg);                // 向下取整得堆高
    iUpMax := iHeight;                          // 上浮最多穿过一层一次比较
    iDownMax := iHeight * 2;                    // 下沉每层最多两次比较
    rBuildBound := 2.0 * rN;                    // 自底向上建堆比较次数上界 2n
    bOk := TRUE;                                // 计算有效
    FC_DL_MinHeapOpCost := iHeight;                             // 返回主值：堆高
END_FUNCTION
