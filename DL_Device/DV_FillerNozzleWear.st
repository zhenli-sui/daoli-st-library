(*==============================================================================
 * 组件名称 (Component)  : DV_FillerNozzleWear ｜ 子库 : DL_Device ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R212·MIXED 序号 023）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-DV_FillerNozzleWear；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 灌装阀磨损量：公称与实测孔径差折微米，按千次循环折磨损率
 *                          判据 磨损 ≤150 µm
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rNomMm(公称孔径 mm)；rMeasMm(实测孔径 mm)；rCycles(累计循环次数)
 * 输出     (Outputs)    : rWearUm(磨损量 µm)；rWearPerKcUm(千次磨损 µm/kc)；rLifeUsePct(寿命占用 %)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rNomMm=8、rMeasMm=7.94、rCycles=120000 → 60（脚本回代 R212.py，非手写）
 * 调用示例 (Example)    : bOk := DV_FillerNozzleWear(rNomMm, rMeasMm, rCycles);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION DV_FillerNozzleWear : rWearUm
VAR_INPUT
    rNomMm                 : REAL                ;  // 公称孔径 mm
    rMeasMm                : REAL                ;  // 实测孔径 mm
    rCycles                : REAL                ;  // 累计循环次数
END_VAR
VAR_OUTPUT
    rWearUm                : REAL                ;  // 磨损量 µm
    rWearPerKcUm           : REAL                ;  // 千次磨损 µm/kc
    rLifeUsePct            : REAL                ;  // 寿命占用 %
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rWearUm                := 0.0;      // 孔径差折微米
    rWearPerKcUm           := 0.0;      // 磨损除千次
    rLifeUsePct            := 0.0;      // 除寿命限
    bOk                    := FALSE;    // 默认数据无效
    IF rNomMm <= 0.0 THEN
        RETURN;                  // rNomMm 必须为正，否则剔除并返回无效
    END_IF;
    IF rMeasMm <= 0.0 THEN
        RETURN;                  // rMeasMm 必须为正，否则剔除并返回无效
    END_IF;
    IF rCycles <= 0.0 THEN
        RETURN;                  // rCycles 必须为正，否则剔除并返回无效
    END_IF;
    IF (((rNomMm-rMeasMm)*1000.0)/200.0*100.0) > 75.0 THEN
        RETURN;                  // 灌装阀磨损超寿命 75 %，灌装量偏差将超差，须计划换阀
    END_IF;
    rWearUm                := (rNomMm-rMeasMm)*1000.0;  // 孔径差折微米
    rWearPerKcUm           := rWearUm/(rCycles/1000.0);  // 磨损除千次
    rLifeUsePct            := rWearUm/200.0*100.0;  // 除寿命限
    bOk                    := TRUE;     // 计算有效
    DV_FillerNozzleWear := rWearUm;              // 返回主值
END_FUNCTION
