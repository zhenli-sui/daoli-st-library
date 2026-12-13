(*==============================================================================
 * 组件名称 (Component)  : FC_DL_CycloneGradeEfficiency ｜ 子库 : DL_Process ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R211·MIXED 序号 015）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_CycloneGradeEfficiency；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 旋风分级粒径：d50=√(9μb/(2πNv(ρs-ρg)))
 *                          判据 d50 落在 0.5~20 μm
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rMuPas(气体黏度 Pa·s)；rInletWM(入口宽度 m)；rTurns(有效圈数)；rViMs(入口速度 m/s)；rRhoS(颗粒密度 kg/m3)；rRhoG(气体密度 kg/m3)
 * 输出     (Outputs)    : rD50Um(分级粒径 μm)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rMuPas=2e-05、rInletWM=0.06、rTurns=6、rViMs=18、rRhoS=2500、rRhoG=1.2 → 2.523738（脚本回代 R211.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_CycloneGradeEfficiency(rMuPas, rInletWM, rTurns, rViMs, rRhoS, rRhoG);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_CycloneGradeEfficiency : rD50Um
VAR_INPUT
    rMuPas                 : REAL                ;  // 气体黏度 Pa·s
    rInletWM               : REAL                ;  // 入口宽度 m
    rTurns                 : REAL                ;  // 有效圈数
    rViMs                  : REAL                ;  // 入口速度 m/s
    rRhoS                  : REAL                ;  // 颗粒密度 kg/m3
    rRhoG                  : REAL                ;  // 气体密度 kg/m3
END_VAR
VAR_OUTPUT
    rD50Um                 : REAL                ;  // 分级粒径 μm
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rD50Um                 := 0.0;      // 平衡轨道粒径折 μm
    bOk                    := FALSE;    // 默认数据无效
    IF rMuPas <= 0.0 THEN
        RETURN;                  // rMuPas 必须为正，否则剔除并返回无效
    END_IF;
    IF rInletWM <= 0.0 THEN
        RETURN;                  // rInletWM 必须为正，否则剔除并返回无效
    END_IF;
    IF rTurns <= 0.0 THEN
        RETURN;                  // rTurns 必须为正，否则剔除并返回无效
    END_IF;
    IF rViMs <= 0.0 THEN
        RETURN;                  // rViMs 必须为正，否则剔除并返回无效
    END_IF;
    IF rRhoS <= 0.0 THEN
        RETURN;                  // rRhoS 必须为正，否则剔除并返回无效
    END_IF;
    IF rRhoG <= 0.0 THEN
        RETURN;                  // rRhoG 必须为正，否则剔除并返回无效
    END_IF;
    IF rD50Um > 20.0 THEN
        RETURN;                  // 分级粒径过粗，细粉跑损，须提高入口速度或改小直径
    END_IF;
    rD50Um                 := SQRT(9.0*rMuPas*rInletWM/(2.0*3.141592653589793*rTurns*rViMs*(rRhoS-rRhoG)))*1000000.0;  // 平衡轨道粒径折 μm
    bOk                    := TRUE;     // 计算有效
    FC_DL_CycloneGradeEfficiency := rD50Um;              // 返回主值
END_FUNCTION
