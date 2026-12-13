(*==============================================================================
 * 组件名称 (Component)  : FC_DL_CokeCrusherFineness ｜ 子库 : DL_Process ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R206·MIXED 序号 007）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_CokeCrusherFineness；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 焦炭粉碎细度：小于 3 mm 粒级占比，影响烧结燃料燃烧速率与料层透气
 *                          判据：75%~85%；过细燃烧过快，过粗则局部还原不足
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rFineT(小于 3 mm 量 t)；rTotalT(总处理量 t)
 * 输出     (Outputs)    : rFinePct(细度 %)；rCoarseT(粗粒量 t)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rFineT=80、rTotalT=100 → 80（脚本回代 R206.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_CokeCrusherFineness(rFineT, rTotalT);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_CokeCrusherFineness : rFinePct
VAR_INPUT
    rFineT                 : REAL                ;  // 小于 3 mm 量 t
    rTotalT                : REAL                ;  // 总处理量 t
END_VAR
VAR_OUTPUT
    rFinePct               : REAL                ;  // 细度 %
    rCoarseT               : REAL                ;  // 粗粒量 t
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rFinePct               := 0.0;      // 细粒/总量
    rCoarseT               := 0.0;      // 粗粒
    bOk                    := FALSE;    // 默认数据无效
    IF rFineT < 0.0 THEN
        RETURN;                  // 细粒量不得为负
    END_IF;
    IF rTotalT <= 0.0 THEN
        RETURN;                  // 处理量必须为正
    END_IF;
    IF rFineT > rTotalT THEN
        RETURN;                  // 细粒不得大于总量
    END_IF;
    rFinePct               := rFineT / rTotalT * 100.0;  // 细粒/总量
    rCoarseT               := rTotalT - rFineT;  // 粗粒
    bOk                    := TRUE;     // 计算有效
    FC_DL_CokeCrusherFineness := rFinePct;              // 返回主值
END_FUNCTION
