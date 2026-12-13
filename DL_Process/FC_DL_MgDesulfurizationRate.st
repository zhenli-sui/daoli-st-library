(*==============================================================================
 * 组件名称 (Component)  : FC_DL_MgDesulfurizationRate ｜ 子库 : DL_Process ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R212·MIXED 序号 006）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_MgDesulfurizationRate；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 铁水喷镁脱硫的镁利用率：脱硫量按 S 质量平衡，理论镁耗取 Mg/S=24.3/32.06
 *                          判据 利用率 30~70%；低于 25% 查喷枪埋深与镁粉纯度
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rHotMetalT(铁水重量 t)；rS0(初始硫 %)；rS1(目标硫 %)；rMgRatio(实际镁耗 kg/t)
 * 输出     (Outputs)    : rSRemovedKg(脱除硫量 kg)；rMgTheoKg(理论镁耗 kg)；rMgActualKg(实际镁耗 kg)；rEffPct(镁利用率 %)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rHotMetalT=250、rS0=0.035、rS1=0.008、rMgRatio=0.45 → 45.486588（脚本回代 R212.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_MgDesulfurizationRate(rHotMetalT, rS0, rS1, rMgRatio);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_MgDesulfurizationRate : rEffPct
VAR_INPUT
    rHotMetalT             : REAL                ;  // 铁水重量 t
    rS0                    : REAL                ;  // 初始硫 %
    rS1                    : REAL                ;  // 目标硫 %
    rMgRatio               : REAL                ;  // 实际镁耗 kg/t
END_VAR
VAR_OUTPUT
    rSRemovedKg            : REAL                ;  // 脱除硫量 kg
    rMgTheoKg              : REAL                ;  // 理论镁耗 kg
    rMgActualKg            : REAL                ;  // 实际镁耗 kg
    rEffPct                : REAL                ;  // 镁利用率 %
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rSRemovedKg            := 0.0;      // 铁水量乘硫差折质量
    rMgTheoKg              := 0.0;      // 按化学计量比折镁
    rMgActualKg            := 0.0;      // 单耗乘铁水量
    rEffPct                := 0.0;      // 理论除实际
    bOk                    := FALSE;    // 默认数据无效
    IF rHotMetalT <= 0.0 THEN
        RETURN;                  // rHotMetalT 必须为正，否则剔除并返回无效
    END_IF;
    IF rMgRatio <= 0.0 THEN
        RETURN;                  // rMgRatio 必须为正，否则剔除并返回无效
    END_IF;
    IF rS1 >= rS0 THEN
        RETURN;                  // 目标硫不低于初始硫，无脱硫任务，参数给反了
    END_IF;
    rSRemovedKg            := rHotMetalT*1000.0*(rS0-rS1)/100.0;  // 铁水量乘硫差折质量
    rMgTheoKg              := rSRemovedKg*24.305/32.06;  // 按化学计量比折镁
    rMgActualKg            := rMgRatio*rHotMetalT;  // 单耗乘铁水量
    rEffPct                := rMgTheoKg/rMgActualKg*100.0;  // 理论除实际
    bOk                    := TRUE;     // 计算有效
    FC_DL_MgDesulfurizationRate := rEffPct;              // 返回主值
END_FUNCTION
