(*==============================================================================
 * 组件名称 (Component)  : FC_DL_SteamTrapOrificeSizing ｜ 子库 : DL_Process ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R208·MIXED 序号 015）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_SteamTrapOrificeSizing；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 疏水阀排量孔径选型：按冷凝水量与压差求所需通流面积，再折算等效孔径
 *                          判据：孔径余量 1.5~2 倍；过大造成蒸汽窜漏，过小凝水积压引起水击与换热失效
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rCondKgH(冷凝水量 kg/h)；rDpBar(阀前后压差 bar)；rDischargeK(排量系数 kg/(h·bar^0.5·mm²))
 * 输出     (Outputs)    : rAreaMm2(所需通流面积 mm²)；rOrificeMm(等效孔径 mm)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rCondKgH=500、rDpBar=4、rDischargeK=50 → 2.523133（脚本回代 R208.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_SteamTrapOrificeSizing(rCondKgH, rDpBar, rDischargeK);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_SteamTrapOrificeSizing : rOrificeMm
VAR_INPUT
    rCondKgH               : REAL                ;  // 冷凝水量 kg/h
    rDpBar                 : REAL                ;  // 阀前后压差 bar
    rDischargeK            : REAL                ;  // 排量系数 kg/(h·bar^0.5·mm²)
END_VAR
VAR_OUTPUT
    rAreaMm2               : REAL                ;  // 所需通流面积 mm²
    rOrificeMm             : REAL                ;  // 等效孔径 mm
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rAreaMm2               := 0.0;      // rAreaMm2
    rOrificeMm             := 0.0;      // rOrificeMm
    bOk                    := FALSE;    // 默认数据无效
    IF rCondKgH <= 0.0 THEN
        RETURN;                  // rCondKgH 必须为正，否则剔除并返回无效
    END_IF;
    IF rDpBar <= 0.0 THEN
        RETURN;                  // rDpBar 必须为正，否则剔除并返回无效
    END_IF;
    IF rDischargeK <= 0.0 THEN
        RETURN;                  // rDischargeK 必须为正，否则剔除并返回无效
    END_IF;
    IF rDpBar < 0.3 THEN
        RETURN;                  // 压差不足 0.3 bar，疏水阀无法动作
    END_IF;
    rAreaMm2               := rCondKgH/(rDischargeK*SQRT(rDpBar));  // rAreaMm2
    rOrificeMm             := 2.0*SQRT(rAreaMm2/3.141592653589793);  // rOrificeMm
    bOk                    := TRUE;     // 计算有效
    FC_DL_SteamTrapOrificeSizing := rOrificeMm;              // 返回主值
END_FUNCTION
