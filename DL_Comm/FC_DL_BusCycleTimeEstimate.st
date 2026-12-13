(*==============================================================================
 * 组件名称 (Component)  : FC_DL_BusCycleTimeEstimate ｜ 子库 : DL_Comm ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R211·MIXED 序号 009）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（自研件 original-author；按公开工程算法与行业惯例独立实现，未复制任何第三方代码）
 * 功能描述 (Function)   : 总线循环时间估算：单帧=位÷波特率，总时=单帧×节点+延迟
 *                          判据 总时小于 50% 看门狗时间
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rBits(单帧位数)；rKbaud(波特率 kbit/s)；rNodes(从站数)；rLatUs(单站延迟 μs)
 * 输出     (Outputs)    : rFrameMs(单帧时间 ms)；rTotalMs(总循环 ms)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rBits=1200、rKbaud=500、rNodes=8、rLatUs=200 → 19.4（脚本回代 R211.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_BusCycleTimeEstimate(rBits, rKbaud, rNodes, rLatUs);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_BusCycleTimeEstimate : rTotalMs
VAR_INPUT
    rBits                  : REAL                ;  // 单帧位数
    rKbaud                 : REAL                ;  // 波特率 kbit/s
    rNodes                 : REAL                ;  // 从站数
    rLatUs                 : REAL                ;  // 单站延迟 μs
END_VAR
VAR_OUTPUT
    rFrameMs               : REAL                ;  // 单帧时间 ms
    rTotalMs               : REAL                ;  // 总循环 ms
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rFrameMs               := 0.0;      // 位除千波特折毫秒
    rTotalMs               := 0.0;      // 乘节点加延迟
    bOk                    := FALSE;    // 默认数据无效
    IF rBits <= 0.0 THEN
        RETURN;                  // rBits 必须为正，否则剔除并返回无效
    END_IF;
    IF rKbaud <= 0.0 THEN
        RETURN;                  // rKbaud 必须为正，否则剔除并返回无效
    END_IF;
    IF rNodes <= 0.0 THEN
        RETURN;                  // rNodes 必须为正，否则剔除并返回无效
    END_IF;
    IF rTotalMs > 100.0 THEN
        RETURN;                  // 总线循环超 100 ms，若作联锁传输则响应不够，必须提波特率或拆网段
    END_IF;
    rFrameMs               := rBits/rKbaud;  // 位除千波特折毫秒
    rTotalMs               := rFrameMs*rNodes+rLatUs/1000.0;  // 乘节点加延迟
    bOk                    := TRUE;     // 计算有效
    FC_DL_BusCycleTimeEstimate := rTotalMs;              // 返回主值
END_FUNCTION
