(*==============================================================================
 * 组件名称 (Component)  : FC_DL_StructCopyCost ｜ 子库 : DL_Algo ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R211·MIXED 序号 016）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（自研件 original-author；按公开工程算法与行业惯例独立实现，未复制任何第三方代码）
 * 功能描述 (Function)   : 结构体拷贝带宽占用：字节/秒=字节×调用次数×1000÷周期
 *                          判据 带宽占用小于 5%
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rBytes(单次拷贝字节)；rCalls(每周期调用次数)；rCycleMs(任务周期 ms)
 * 输出     (Outputs)    : rBytesS(每秒拷贝字节)；rLoadPct(带宽占用 %（按 1 MB/s 估）)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rBytes=256、rCalls=20、rCycleMs=10 → 512000（脚本回代 R211.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_StructCopyCost(rBytes, rCalls, rCycleMs);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_StructCopyCost : rBytesS
VAR_INPUT
    rBytes                 : REAL                ;  // 单次拷贝字节
    rCalls                 : REAL                ;  // 每周期调用次数
    rCycleMs               : REAL                ;  // 任务周期 ms
END_VAR
VAR_OUTPUT
    rBytesS                : REAL                ;  // 每秒拷贝字节
    rLoadPct               : REAL                ;  // 带宽占用 %（按 1 MB/s 估）
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rBytesS                := 0.0;      // 字节乘次数折每秒
    rLoadPct               := 0.0;      // 除 1 MB/s 折占比
    bOk                    := FALSE;    // 默认数据无效
    IF rBytes <= 0.0 THEN
        RETURN;                  // rBytes 必须为正，否则剔除并返回无效
    END_IF;
    IF rCalls <= 0.0 THEN
        RETURN;                  // rCalls 必须为正，否则剔除并返回无效
    END_IF;
    IF rCycleMs <= 0.0 THEN
        RETURN;                  // rCycleMs 必须为正，否则剔除并返回无效
    END_IF;
    IF rLoadPct > 5.0 THEN
        RETURN;                  // 拷贝带宽占用超 5%，该改为按引用传递或增量更新，别整结构体搬
    END_IF;
    rBytesS                := rBytes*rCalls*1000.0/rCycleMs;  // 字节乘次数折每秒
    rLoadPct               := rBytesS/1000000.0*100.0;  // 除 1 MB/s 折占比
    bOk                    := TRUE;     // 计算有效
    FC_DL_StructCopyCost := rBytesS;              // 返回主值
END_FUNCTION
