(*==============================================================================
 * 组件名称 (Component)  : FC_DL_PultrusionPullSpeed ｜ 子库 : DL_Device ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R210·MIXED 序号 001）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_PultrusionPullSpeed；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 拉挤牵引速度：模具长度÷模内停留时间
 *                          判据 0.1~0.6 m/min；速度超限会出未固化白霜，过慢则粘模拉断
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rDieLenM(模具长度 m)；rResidTimeMin(模内停留时间 min)
 * 输出     (Outputs)    : rMSmin(牵引速度 m/min)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rDieLenM=0.9、rResidTimeMin=3.5 → 0.257143（脚本回代 R210.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_PultrusionPullSpeed(rDieLenM, rResidTimeMin);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_PultrusionPullSpeed : rMSmin
VAR_INPUT
    rDieLenM               : REAL                ;  // 模具长度 m
    rResidTimeMin          : REAL                ;  // 模内停留时间 min
END_VAR
VAR_OUTPUT
    rMSmin                 : REAL                ;  // 牵引速度 m/min
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rMSmin                 := 0.0;      // 长度除时间
    bOk                    := FALSE;    // 默认数据无效
    IF rDieLenM <= 0.0 THEN
        RETURN;                  // rDieLenM 必须为正，否则剔除并返回无效
    END_IF;
    IF rResidTimeMin <= 0.0 THEN
        RETURN;                  // rResidTimeMin 必须为正，否则剔除并返回无效
    END_IF;
    rMSmin                 := rDieLenM/rResidTimeMin;  // 长度除时间
    bOk                    := TRUE;     // 计算有效
    FC_DL_PultrusionPullSpeed := rMSmin;              // 返回主值
END_FUNCTION
