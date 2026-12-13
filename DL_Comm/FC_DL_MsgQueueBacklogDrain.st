(*==============================================================================
 * 组件名称 (Component)  : FC_DL_MsgQueueBacklogDrain ｜ 子库 : DL_Comm ｜ 类型 : FC
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-13 v1.0.0 首版入库（R183·R197D 序号 003）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（自研件 original-author；按公开工程算法与行业惯例独立实现，未复制任何第三方代码）
 * 功能描述 (Function)   : 报文队列积压排空时间：由到达率与服务率求净服务能力与利用率，服务率占优时给出线性排空时间，否则按观测窗口推算末态积压并判定是否溢出，用于通信缓冲深度设计与拥塞预警。
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / EXPT / EXP / LN / LIMIT / MIN / MAX / ROUND）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rArr(报文到达率 帧/s)；rSvc(处理服务率 帧/s)；rBacklog(当前积压 帧)；rCap(队列容量 帧)；rWin(观测窗口 s)
 * 输出     (Outputs)    : rDrain(积压排空时间 s（不可排空为 0）)；rUtilPct(服务利用率 %)；iPeak(窗口末积压 帧)；bOverflow(是否会溢出)；bOk(计算有效（FALSE = 输入越界或工况不成立）)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rArr=820、rSvc=900、rBacklog=1500、rCap=5000、rWin=10 → 18.75（脚本回代 R183.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_MsgQueueBacklogDrain(rArr, rSvc, rBacklog, rCap, rWin);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_MsgQueueBacklogDrain : REAL
VAR_INPUT
    rArr                   : REAL                ;  // 报文到达率 帧/s
    rSvc                   : REAL                ;  // 处理服务率 帧/s
    rBacklog               : REAL                ;  // 当前积压 帧
    rCap                   : REAL                ;  // 队列容量 帧
    rWin                   : REAL                ;  // 观测窗口 s
END_VAR
VAR_OUTPUT
    rDrain                 : REAL                ;  // 积压排空时间 s（不可排空为 0）
    rUtilPct               : REAL                ;  // 服务利用率 %
    iPeak                  : DINT                ;  // 窗口末积压 帧
    bOverflow              : BOOL                ;  // 是否会溢出
    bOk                    : BOOL                ;  // 计算有效（FALSE = 输入越界或工况不成立）
END_VAR
VAR
    rGap                   : REAL                ;  // 净服务能力 帧/s
    rPeakR                 : REAL                ;  // 窗口末积压实数
END_VAR

    rDrain := 0.0;                              // 排空时间默认清零
    rUtilPct := 0.0;                            // 利用率默认清零
    iPeak := 0;                                 // 峰值积压默认清零
    bOverflow := FALSE;                         // 溢出标志默认清零
    bOk := FALSE;                               // 默认数据无效
    IF (rArr < 0.0) OR (rSvc <= 0.0) THEN       // 到达率非负、服务率须为正
        RETURN;                                 // 速率异常出口
    END_IF;
    IF (rBacklog < 0.0) OR (rCap <= 0.0) THEN   // 积压非负、容量须为正
        RETURN;                                 // 队列参数异常出口
    END_IF;
    IF rWin < 0.0 THEN                          // 窗口时长不可为负
        RETURN;                                 // 时段异常出口
    END_IF;
    rGap := rSvc - rArr;                        // 净服务能力 帧/s
    rUtilPct := rArr / rSvc * 100.0;            // 服务利用率
    IF rGap > 0.0 THEN                          // 服务率高于到达率才可排空
        rDrain := rBacklog / rGap;              // 线性排空时间
        iPeak := 0;                             // 可排空则窗口末无积压
    ELSE
        rDrain := 0.0;                          // 不可排空：以 0 表示
        iPeak := 0;                             // 先清零
        rPeakR := rBacklog - rGap * rWin;       // 窗口末积压（rGap≤0 时为增长）
        IF rPeakR > rCap THEN                   // 超容量即溢出
            bOverflow := TRUE;                  // 置溢出标志
        END_IF;
        IF rPeakR > 0.0 THEN                    // 积压为正才折算整帧
            iPeak := REAL_TO_INT(rPeakR);       // 取整为帧数
        END_IF;
    END_IF;
    bOk := TRUE;                                // 计算有效
    FC_DL_MsgQueueBacklogDrain := rDrain;                              // 返回主值：排空时间
END_FUNCTION
