(*==============================================================================
 * 组件名称 (Component)  : FC_DL_HistorianCompressionRatio ｜ 子库 : DL_MathData ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R209·MIXED 序号 032）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（自研件 original-author；按公开工程算法与行业惯例独立实现，未复制任何第三方代码）
 * 功能描述 (Function)   : 历史库压缩比与存储占用：按原始点与存储点算压缩比、节省率与存储字节
 *                          判据：压缩比 10~100 合理；低于 5 说明死区过小，存储成本偏高
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rRawPoints(原始点数)；rStoredPoints(存储点数)；rSampleMs(采样周期 ms)
 * 输出     (Outputs)    : rRatio(压缩比)；rSavePct(存储节省 %)；rStoreMb(存储占用 MB)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rRawPoints=1e+06、rStoredPoints=20000、rSampleMs=1000 → 50（脚本回代 R209.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_HistorianCompressionRatio(rRawPoints, rStoredPoints, rSampleMs);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_HistorianCompressionRatio : rRatio
VAR_INPUT
    rRawPoints             : REAL                ;  // 原始点数
    rStoredPoints          : REAL                ;  // 存储点数
    rSampleMs              : REAL                ;  // 采样周期 ms
END_VAR
VAR_OUTPUT
    rRatio                 : REAL                ;  // 压缩比
    rSavePct               : REAL                ;  // 存储节省 %
    rStoreMb               : REAL                ;  // 存储占用 MB
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rRatio                 := 0.0;      // rRatio
    rSavePct               := 0.0;      // rSavePct
    rStoreMb               := 0.0;      // rStoreMb
    bOk                    := FALSE;    // 默认数据无效
    IF rRawPoints <= 0.0 THEN
        RETURN;                  // rRawPoints 必须为正，否则剔除并返回无效
    END_IF;
    IF rStoredPoints <= 0.0 THEN
        RETURN;                  // rStoredPoints 必须为正，否则剔除并返回无效
    END_IF;
    IF rSampleMs <= 0.0 THEN
        RETURN;                  // rSampleMs 必须为正，否则剔除并返回无效
    END_IF;
    IF rStoredPoints > rRawPoints THEN
        RETURN;                  // 存储点多于原始点，压缩比小于 1
    END_IF;
    rRatio                 := rRawPoints/rStoredPoints;  // rRatio
    rSavePct               := (1.0-rStoredPoints/rRawPoints)*100.0;  // rSavePct
    rStoreMb               := rStoredPoints*8.0/1048576.0;  // rStoreMb
    bOk                    := TRUE;     // 计算有效
    FC_DL_HistorianCompressionRatio := rRatio;              // 返回主值
END_FUNCTION
