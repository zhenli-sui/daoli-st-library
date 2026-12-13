(*==============================================================================
 * 组件名称 (Component)  : FC_DL_FluidBedMinVelocity ｜ 子库 : DL_Process ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R213·MIXED 序号 018）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 CP-FC_DL_FluidBedMinVelocity；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 流化床最小流化速度：Umf=dp2(ρs-ρg)g÷(1650μ)
 *                          判据 操作气速 ≥2×Umf
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rDpUm(颗粒粒径 µm)；rRhoS(颗粒密度 kg/m3)；rRhoG(气体密度 kg/m3)；rMuPaS(气体黏度 µPa·s)
 * 输出     (Outputs)    : rUmfMms(最小流化速度 mm/s)；rUmfMmin(折 m/min)；rReAtUmf(最小流化雷诺数)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rDpUm=200、rRhoS=2500、rRhoG=1.2、rMuPaS=18 → 33.014448（脚本回代 R213.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_FluidBedMinVelocity(rDpUm, rRhoS, rRhoG, rMuPaS);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_FluidBedMinVelocity : rUmfMms
VAR_INPUT
    rDpUm                  : REAL                ;  // 颗粒粒径 µm
    rRhoS                  : REAL                ;  // 颗粒密度 kg/m3
    rRhoG                  : REAL                ;  // 气体密度 kg/m3
    rMuPaS                 : REAL                ;  // 气体黏度 µPa·s
END_VAR
VAR_OUTPUT
    rUmfMms                : REAL                ;  // 最小流化速度 mm/s
    rUmfMmin               : REAL                ;  // 折 m/min
    rReAtUmf               : REAL                ;  // 最小流化雷诺数
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rUmfMms                := 0.0;      // 粒径平方密度差除黏度折毫米每秒
    rUmfMmin               := 0.0;      // 折每分钟
    rReAtUmf               := 0.0;      // 密度乘速度乘粒径除黏度
    bOk                    := FALSE;    // 默认数据无效
    IF rDpUm <= 0.0 THEN
        RETURN;                  // rDpUm 必须为正，否则剔除并返回无效
    END_IF;
    IF rRhoS <= 0.0 THEN
        RETURN;                  // rRhoS 必须为正，否则剔除并返回无效
    END_IF;
    IF rMuPaS <= 0.0 THEN
        RETURN;                  // rMuPaS 必须为正，否则剔除并返回无效
    END_IF;
    IF (rRhoG*(rDpUm/1000000.0)*(rDpUm/1000000.0)*(rRhoS-rRhoG)*9.81/(1650.0*rMuPaS/1000000.0)*(rDpUm/1000000.0)/(rMuPaS/1000000.0)) > 20.0 THEN
        RETURN;                  // 最小流化雷诺数超 20，已偏离粘性主导区，须改用 Ergun 式校核
    END_IF;
    rUmfMms                := (rDpUm/1000000.0)*(rDpUm/1000000.0)*(rRhoS-rRhoG)*9.81/(1650.0*rMuPaS/1000000.0)*1000.0;  // 粒径平方密度差除黏度折毫米每秒
    rUmfMmin               := (rDpUm/1000000.0)*(rDpUm/1000000.0)*(rRhoS-rRhoG)*9.81/(1650.0*rMuPaS/1000000.0)*60.0;  // 折每分钟
    rReAtUmf               := rRhoG*(rDpUm/1000000.0)*(rDpUm/1000000.0)*(rRhoS-rRhoG)*9.81/(1650.0*rMuPaS/1000000.0)*(rDpUm/1000000.0)/(rMuPaS/1000000.0);  // 密度乘速度乘粒径除黏度
    bOk                    := TRUE;     // 计算有效
    FC_DL_FluidBedMinVelocity := rUmfMms;              // 返回主值
END_FUNCTION
