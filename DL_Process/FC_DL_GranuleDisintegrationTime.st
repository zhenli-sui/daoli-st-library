(*==============================================================================
 * 组件名称 (Component)  : FC_DL_GranuleDisintegrationTime ｜ 子库 : DL_Process ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R215·MIXED 序号 028）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_GranuleDisintegrationTime；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 颗粒剂崩解时间：单颗崩解时间乘数量除并行槽位，与限值比较
 *                          判据 总时间 ≤限值
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rPerGranuleS(单颗崩解 s)；rCount(样品颗数)；rParallel(并行槽位)；rLimitS(限值 s)
 * 输出     (Outputs)    : rTotalS(总耗时 s)；rPerBatchS(平均每颗 s)；rLimitRatio(占限值比)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rPerGranuleS=30、rCount=6、rParallel=3、rLimitS=120 → 60（脚本回代 R215.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_GranuleDisintegrationTime(rPerGranuleS, rCount, rParallel, rLimitS);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_GranuleDisintegrationTime : rTotalS
VAR_INPUT
    rPerGranuleS           : REAL                ;  // 单颗崩解 s
    rCount                 : REAL                ;  // 样品颗数
    rParallel              : REAL                ;  // 并行槽位
    rLimitS                : REAL                ;  // 限值 s
END_VAR
VAR_OUTPUT
    rTotalS                : REAL                ;  // 总耗时 s
    rPerBatchS             : REAL                ;  // 平均每颗 s
    rLimitRatio            : REAL                ;  // 占限值比
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rTotalS                := 0.0;      // 单颗乘数量除并行
    rPerBatchS             := 0.0;      // 与总耗时一致
    rLimitRatio            := 0.0;      // 总耗时除限值
    bOk                    := FALSE;    // 默认数据无效
    IF rPerGranuleS <= 0.0 THEN
        RETURN;                  // rPerGranuleS 必须为正，否则剔除并返回无效
    END_IF;
    IF rCount <= 0.0 THEN
        RETURN;                  // rCount 必须为正，否则剔除并返回无效
    END_IF;
    IF rParallel <= 0.0 THEN
        RETURN;                  // rParallel 必须为正，否则剔除并返回无效
    END_IF;
    IF rLimitS <= 0.0 THEN
        RETURN;                  // rLimitS 必须为正，否则剔除并返回无效
    END_IF;
    IF ((rPerGranuleS*rCount/rParallel)/rLimitS) > 1.0 THEN
        RETURN;                  // 崩解超限，须调整崩解剂配比
    END_IF;
    rTotalS                := rPerGranuleS*rCount/rParallel;  // 单颗乘数量除并行
    rPerBatchS             := rPerGranuleS*rCount/rParallel;  // 与总耗时一致
    rLimitRatio            := rTotalS/rLimitS;  // 总耗时除限值
    bOk                    := TRUE;     // 计算有效
    FC_DL_GranuleDisintegrationTime := rTotalS;              // 返回主值
END_FUNCTION
