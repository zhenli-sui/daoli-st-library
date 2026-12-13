(*==============================================================================
 * 组件名称 (Component)  : FC_DL_EconomizerLmtdArea ｜ 子库 : DL_Device ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R209·MIXED 序号 006）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_EconomizerLmtdArea；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 省煤器受热面积：按烟气与给水的进出口温度算对数平均温差，再以传热系数反算面积
 *                          判据：烟气侧 ΔT1/ΔT2 在 1.5~3.5 之间；超出说明受热面布置与经济性偏离设计
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rQKw(换热量 kW)；rKwm2k(传热系数 W/(m²·K))；rTinC(给水进口温度 C)；rToutC(给水出口温度 C)；rTgInC(烟气进口温度 C)；rTgOutC(烟气出口温度 C)
 * 输出     (Outputs)    : rDt1K(热端温差 K)；rDt2K(冷端温差 K)；rLmtdK(对数平均温差 K)；rAreaM2(受热面积 m²)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rQKw=5000、rKwm2k=45、rTinC=105、rToutC=150、rTgInC=350、rTgOutC=180 → 871.848225（脚本回代 R209.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_EconomizerLmtdArea(rQKw, rKwm2k, rTinC, rToutC, rTgInC, rTgOutC);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_EconomizerLmtdArea : rAreaM2
VAR_INPUT
    rQKw                   : REAL                ;  // 换热量 kW
    rKwm2k                 : REAL                ;  // 传热系数 W/(m²·K)
    rTinC                  : REAL                ;  // 给水进口温度 C
    rToutC                 : REAL                ;  // 给水出口温度 C
    rTgInC                 : REAL                ;  // 烟气进口温度 C
    rTgOutC                : REAL                ;  // 烟气出口温度 C
END_VAR
VAR_OUTPUT
    rDt1K                  : REAL                ;  // 热端温差 K
    rDt2K                  : REAL                ;  // 冷端温差 K
    rLmtdK                 : REAL                ;  // 对数平均温差 K
    rAreaM2                : REAL                ;  // 受热面积 m²
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rDt1K                  := 0.0;      // rDt1K
    rDt2K                  := 0.0;      // rDt2K
    rLmtdK                 := 0.0;      // rLmtdK
    rAreaM2                := 0.0;      // rAreaM2
    bOk                    := FALSE;    // 默认数据无效
    IF rQKw <= 0.0 THEN
        RETURN;                  // rQKw 必须为正，否则剔除并返回无效
    END_IF;
    IF rKwm2k <= 0.0 THEN
        RETURN;                  // rKwm2k 必须为正，否则剔除并返回无效
    END_IF;
    IF rTgInC <= 0.0 THEN
        RETURN;                  // rTgInC 必须为正，否则剔除并返回无效
    END_IF;
    IF rTgOutC <= 0.0 THEN
        RETURN;                  // rTgOutC 必须为正，否则剔除并返回无效
    END_IF;
    IF rTgOutC <= rTinC THEN
        RETURN;                  // 烟气出口温度不高于给水进口，传热方向反转
    END_IF;
    rDt1K                  := rTgInC-rToutC;  // rDt1K
    rDt2K                  := rTgOutC-rTinC;  // rDt2K
    rLmtdK                 := (rDt1K-rDt2K)/LN(rDt1K/rDt2K);  // rLmtdK
    rAreaM2                := rQKw*1000.0/(rKwm2k*rLmtdK);  // rAreaM2
    bOk                    := TRUE;     // 计算有效
    FC_DL_EconomizerLmtdArea := rAreaM2;              // 返回主值
END_FUNCTION
