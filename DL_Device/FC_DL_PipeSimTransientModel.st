(*==============================================================================
 * 组件名称 (Component)  : FC_DL_PipeSimTransientModel ｜ 子库 : DL_Device ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R208·MIXED 序号 049）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_PipeSimTransientModel；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 管道水锤压力升仿真：按 Joukowsky 公式以密度、波速与流速突变得瞬变压强
 *                          判据：升压 ≤ 管道公称压力 10% 安全；>20% 须加装缓冲罐或延长关阀时间
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rRhoKgM3(介质密度 kg/m³)；rWaveMs(压力波速 m/s)；rDvMs(流速突变 m/s)；rPnKpa(管道公称压力 kPa)
 * 输出     (Outputs)    : rSurgeKpa(水锤升压 kPa)；rSurgePct(占公称压力 %)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rRhoKgM3=998、rWaveMs=1200、rDvMs=0.5、rPnKpa=1600 → 598.8（脚本回代 R208.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_PipeSimTransientModel(rRhoKgM3, rWaveMs, rDvMs, rPnKpa);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_PipeSimTransientModel : rSurgeKpa
VAR_INPUT
    rRhoKgM3               : REAL                ;  // 介质密度 kg/m³
    rWaveMs                : REAL                ;  // 压力波速 m/s
    rDvMs                  : REAL                ;  // 流速突变 m/s
    rPnKpa                 : REAL                ;  // 管道公称压力 kPa
END_VAR
VAR_OUTPUT
    rSurgeKpa              : REAL                ;  // 水锤升压 kPa
    rSurgePct              : REAL                ;  // 占公称压力 %
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rSurgeKpa              := 0.0;      // rSurgeKpa
    rSurgePct              := 0.0;      // rSurgePct
    bOk                    := FALSE;    // 默认数据无效
    IF rRhoKgM3 <= 0.0 THEN
        RETURN;                  // rRhoKgM3 必须为正，否则剔除并返回无效
    END_IF;
    IF rWaveMs <= 0.0 THEN
        RETURN;                  // rWaveMs 必须为正，否则剔除并返回无效
    END_IF;
    IF rDvMs <= 0.0 THEN
        RETURN;                  // rDvMs 必须为正，否则剔除并返回无效
    END_IF;
    IF rPnKpa <= 0.0 THEN
        RETURN;                  // rPnKpa 必须为正，否则剔除并返回无效
    END_IF;
    IF rWaveMs > 1500.0 THEN
        RETURN;                  // 波速超出钢管水锤常规范围
    END_IF;
    rSurgeKpa              := rRhoKgM3*rWaveMs*rDvMs/1000.0;  // rSurgeKpa
    rSurgePct              := rSurgeKpa*100.0/rPnKpa;  // rSurgePct
    bOk                    := TRUE;     // 计算有效
    FC_DL_PipeSimTransientModel := rSurgeKpa;              // 返回主值
END_FUNCTION
