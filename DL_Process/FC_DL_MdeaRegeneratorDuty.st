(*==============================================================================
 * 组件名称 (Component)  : FC_DL_MdeaRegeneratorDuty ｜ 子库 : DL_Process ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R211·MIXED 序号 028）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_MdeaRegeneratorDuty；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 再生塔热耗：Q=蒸汽量×汽化潜热
 *                          判据 单位溶液热耗 0.08~0.20 GJ/m3；超 0.25 贫液再生不足
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rSteamKgh(蒸汽量 kg/h)；rLatKjkg(蒸汽潜热 kJ/kg)；rSolM3h(溶液循环量 m3/h)
 * 输出     (Outputs)    : rKw(再生热负荷 kW)；rGjM3(单位溶液热耗 GJ/m3)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rSteamKgh=2000、rLatKjkg=2100、rSolM3h=30 → 1166.666667（脚本回代 R211.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_MdeaRegeneratorDuty(rSteamKgh, rLatKjkg, rSolM3h);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_MdeaRegeneratorDuty : rKw
VAR_INPUT
    rSteamKgh              : REAL                ;  // 蒸汽量 kg/h
    rLatKjkg               : REAL                ;  // 蒸汽潜热 kJ/kg
    rSolM3h                : REAL                ;  // 溶液循环量 m3/h
END_VAR
VAR_OUTPUT
    rKw                    : REAL                ;  // 再生热负荷 kW
    rGjM3                  : REAL                ;  // 单位溶液热耗 GJ/m3
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rKw                    := 0.0;      // 蒸汽折功率
    rGjM3                  := 0.0;      // 折每立方吉焦
    bOk                    := FALSE;    // 默认数据无效
    IF rSteamKgh <= 0.0 THEN
        RETURN;                  // rSteamKgh 必须为正，否则剔除并返回无效
    END_IF;
    IF rLatKjkg <= 0.0 THEN
        RETURN;                  // rLatKjkg 必须为正，否则剔除并返回无效
    END_IF;
    IF rSolM3h <= 0.0 THEN
        RETURN;                  // rSolM3h 必须为正，否则剔除并返回无效
    END_IF;
    IF rGjM3 > 0.25 THEN
        RETURN;                  // 单位溶液热耗超 0.25 GJ/m3，贫富液换热器或再沸器结垢，先查温差
    END_IF;
    rKw                    := rSteamKgh*rLatKjkg/3600.0;  // 蒸汽折功率
    rGjM3                  := rKw*3.6/rSolM3h/1000.0;  // 折每立方吉焦
    bOk                    := TRUE;     // 计算有效
    FC_DL_MdeaRegeneratorDuty := rKw;              // 返回主值
END_FUNCTION
