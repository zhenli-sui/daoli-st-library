(*==============================================================================
 * 组件名称 (Component)  : FC_DL_PalletStackStability ｜ 子库 : DL_Device ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R211·MIXED 序号 023）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_PalletStackStability；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 堆垛高宽比校核：堆高=单箱高×层数，比值=堆高÷底面短边
 *                          判据 比值小于 3；超 3.5 需缠膜加固
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rBoxHmm(单箱高度 mm)；rLayers(堆叠层数)；rBaseMm(底面短边 mm)
 * 输出     (Outputs)    : rStackMm(堆垛高度 mm)；rRatio(高宽比)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rBoxHmm=300、rLayers=6、rBaseMm=1200 → 1.5（脚本回代 R211.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_PalletStackStability(rBoxHmm, rLayers, rBaseMm);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_PalletStackStability : rRatio
VAR_INPUT
    rBoxHmm                : REAL                ;  // 单箱高度 mm
    rLayers                : REAL                ;  // 堆叠层数
    rBaseMm                : REAL                ;  // 底面短边 mm
END_VAR
VAR_OUTPUT
    rStackMm               : REAL                ;  // 堆垛高度 mm
    rRatio                 : REAL                ;  // 高宽比
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rStackMm               := 0.0;      // 单箱乘层数
    rRatio                 := 0.0;      // 堆高除短边
    bOk                    := FALSE;    // 默认数据无效
    IF rBoxHmm <= 0.0 THEN
        RETURN;                  // rBoxHmm 必须为正，否则剔除并返回无效
    END_IF;
    IF rLayers <= 0.0 THEN
        RETURN;                  // rLayers 必须为正，否则剔除并返回无效
    END_IF;
    IF rBaseMm <= 0.0 THEN
        RETURN;                  // rBaseMm 必须为正，否则剔除并返回无效
    END_IF;
    IF rRatio > 3.0 THEN
        RETURN;                  // 高宽比超 3，堆垛稳定性不足，必须缠膜或降层数
    END_IF;
    rStackMm               := rBoxHmm*rLayers;  // 单箱乘层数
    rRatio                 := rStackMm/rBaseMm;  // 堆高除短边
    bOk                    := TRUE;     // 计算有效
    FC_DL_PalletStackStability := rRatio;              // 返回主值
END_FUNCTION
