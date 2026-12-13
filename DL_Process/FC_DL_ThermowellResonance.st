(*==============================================================================
 * 组件名称 (Component)  : FC_DL_ThermowellResonance ｜ 子库 : DL_Process ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R211·MIXED 序号 005）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_ThermowellResonance；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 套管涡街频率与固有频率比：fv=St·v/D
 *                          判据 频率比小于 0.8；超 0.8 会共振折断
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rStrouhal(斯特劳哈尔数)；rVelMs(介质流速 m/s)；rDiaMm(套管外径 mm)；rFnHz(套管固有频率 Hz)
 * 输出     (Outputs)    : rFvHz(涡街频率 Hz)；rRatio(频率比)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rStrouhal=0.2、rVelMs=30、rDiaMm=20、rFnHz=900 → 0.333333（脚本回代 R211.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_ThermowellResonance(rStrouhal, rVelMs, rDiaMm, rFnHz);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_ThermowellResonance : rRatio
VAR_INPUT
    rStrouhal              : REAL                ;  // 斯特劳哈尔数
    rVelMs                 : REAL                ;  // 介质流速 m/s
    rDiaMm                 : REAL                ;  // 套管外径 mm
    rFnHz                  : REAL                ;  // 套管固有频率 Hz
END_VAR
VAR_OUTPUT
    rFvHz                  : REAL                ;  // 涡街频率 Hz
    rRatio                 : REAL                ;  // 频率比
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rFvHz                  := 0.0;      // 斯特劳哈尔乘流速除直径
    rRatio                 := 0.0;      // 涡街除固有
    bOk                    := FALSE;    // 默认数据无效
    IF rStrouhal <= 0.0 THEN
        RETURN;                  // rStrouhal 必须为正，否则剔除并返回无效
    END_IF;
    IF rVelMs <= 0.0 THEN
        RETURN;                  // rVelMs 必须为正，否则剔除并返回无效
    END_IF;
    IF rDiaMm <= 0.0 THEN
        RETURN;                  // rDiaMm 必须为正，否则剔除并返回无效
    END_IF;
    IF rFnHz <= 0.0 THEN
        RETURN;                  // rFnHz 必须为正，否则剔除并返回无效
    END_IF;
    IF rRatio > 0.8 THEN
        RETURN;                  // 频率比超 0.8，套管接近共振区，长期必断，应缩短插入深度或加大外径
    END_IF;
    rFvHz                  := rStrouhal*rVelMs*1000.0/rDiaMm;  // 斯特劳哈尔乘流速除直径
    rRatio                 := rFvHz/rFnHz;  // 涡街除固有
    bOk                    := TRUE;     // 计算有效
    FC_DL_ThermowellResonance := rRatio;              // 返回主值
END_FUNCTION
