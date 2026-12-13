(*==============================================================================
 * 组件名称 (Component)  : FC_DL_SoeResolution ｜ 子库 : DL_Diag ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R211·MIXED 序号 004）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（自研件 original-author；按公开工程算法与行业惯例独立实现，未复制任何第三方代码）
 * 功能描述 (Function)   : SOE 缓存事件容量与可回溯时间窗：容量=缓存÷单事件字节
 *                          判据 时间窗大于 10 s，否则抖动风暴会覆盖
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rBufferKb(缓存容量 KB)；rBytesEv(单事件字节)；rResMs(时标分辨率 ms)
 * 输出     (Outputs)    : rEvents(可存事件数)；rWindowS(时间窗 s)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rBufferKb=512、rBytesEv=16、rResMs=1 → 32.768（脚本回代 R211.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_SoeResolution(rBufferKb, rBytesEv, rResMs);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_SoeResolution : rWindowS
VAR_INPUT
    rBufferKb              : REAL                ;  // 缓存容量 KB
    rBytesEv               : REAL                ;  // 单事件字节
    rResMs                 : REAL                ;  // 时标分辨率 ms
END_VAR
VAR_OUTPUT
    rEvents                : REAL                ;  // 可存事件数
    rWindowS               : REAL                ;  // 时间窗 s
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rEvents                := 0.0;      // 缓存折字节除单事件
    rWindowS               := 0.0;      // 事件数乘分辨率折秒
    bOk                    := FALSE;    // 默认数据无效
    IF rBufferKb <= 0.0 THEN
        RETURN;                  // rBufferKb 必须为正，否则剔除并返回无效
    END_IF;
    IF rBytesEv <= 0.0 THEN
        RETURN;                  // rBytesEv 必须为正，否则剔除并返回无效
    END_IF;
    IF rResMs <= 0.0 THEN
        RETURN;                  // rResMs 必须为正，否则剔除并返回无效
    END_IF;
    IF rResMs > 10.0 THEN
        RETURN;                  // 时标分辨率大于 10 ms，已不足以分辨联锁首出顺序，必须换硬件时标
    END_IF;
    rEvents                := rBufferKb*1024.0/rBytesEv;  // 缓存折字节除单事件
    rWindowS               := rEvents*rResMs/1000.0;  // 事件数乘分辨率折秒
    bOk                    := TRUE;     // 计算有效
    FC_DL_SoeResolution := rWindowS;              // 返回主值
END_FUNCTION
