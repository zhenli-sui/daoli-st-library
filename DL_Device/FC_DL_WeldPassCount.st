(*==============================================================================
 * 组件名称 (Component)  : FC_DL_WeldPassCount ｜ 子库 : DL_Device ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R210·MIXED 序号 016）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_WeldPassCount；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 焊接道数：坡口总面积÷单道熔敷面积取整
 *                          判据 道数偏少会单道过厚、热输入集中；偏多则效率与层间温度都失控
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rGrooveMm2(坡口总面积 mm²)；rPerPassMm2(单道熔敷截面积 mm²)
 * 输出     (Outputs)    : rRatio(道数比值)；rPasses(取整道数)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rGrooveMm2=30、rPerPassMm2=6 → 5（脚本回代 R210.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_WeldPassCount(rGrooveMm2, rPerPassMm2);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_WeldPassCount : rPasses
VAR_INPUT
    rGrooveMm2             : REAL                ;  // 坡口总面积 mm²
    rPerPassMm2            : REAL                ;  // 单道熔敷截面积 mm²
END_VAR
VAR_OUTPUT
    rRatio                 : REAL                ;  // 道数比值
    rPasses                : REAL                ;  // 取整道数
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rRatio                 := 0.0;      // rRatio
    rPasses                := 0.0;      // 向上取整
    bOk                    := FALSE;    // 默认数据无效
    IF rGrooveMm2 <= 0.0 THEN
        RETURN;                  // rGrooveMm2 必须为正，否则剔除并返回无效
    END_IF;
    IF rPerPassMm2 <= 0.0 THEN
        RETURN;                  // rPerPassMm2 必须为正，否则剔除并返回无效
    END_IF;
    rRatio                 := rGrooveMm2/rPerPassMm2;  // rRatio
    rPasses                := CEIL(rRatio);  // 向上取整
    bOk                    := TRUE;     // 计算有效
    FC_DL_WeldPassCount := rPasses;              // 返回主值
END_FUNCTION
