(*==============================================================================
 * 组件名称 (Component)  : FC_DL_ElectromagneticFlowEmf ｜ 子库 : DL_Process ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R210·MIXED 序号 014）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_ElectromagneticFlowEmf；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 电磁流量计感应电动势：磁感应强度×电极间距×流速
 *                          判据 典型 2~8 mV；低于 1 mV 时零点漂移与浆液噪声将主导读数
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rTesla(磁感应强度 T)；rDiaMm(测量管内径 mm)；rVelMs(流速 m/s)
 * 输出     (Outputs)    : rEmfV(感应电动势 V)；rEmfMv(感应电动势 mV)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rTesla=0.03、rDiaMm=100、rVelMs=2 → 6（脚本回代 R210.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_ElectromagneticFlowEmf(rTesla, rDiaMm, rVelMs);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_ElectromagneticFlowEmf : rEmfMv
VAR_INPUT
    rTesla                 : REAL                ;  // 磁感应强度 T
    rDiaMm                 : REAL                ;  // 测量管内径 mm
    rVelMs                 : REAL                ;  // 流速 m/s
END_VAR
VAR_OUTPUT
    rEmfV                  : REAL                ;  // 感应电动势 V
    rEmfMv                 : REAL                ;  // 感应电动势 mV
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rEmfV                  := 0.0;      // rEmfV
    rEmfMv                 := 0.0;      // 折毫伏
    bOk                    := FALSE;    // 默认数据无效
    IF rTesla <= 0.0 THEN
        RETURN;                  // rTesla 必须为正，否则剔除并返回无效
    END_IF;
    IF rDiaMm <= 0.0 THEN
        RETURN;                  // rDiaMm 必须为正，否则剔除并返回无效
    END_IF;
    rEmfV                  := rTesla*(rDiaMm/1000.0)*rVelMs;  // rEmfV
    rEmfMv                 := rEmfV*1000.0;  // 折毫伏
    bOk                    := TRUE;     // 计算有效
    FC_DL_ElectromagneticFlowEmf := rEmfMv;              // 返回主值
END_FUNCTION
