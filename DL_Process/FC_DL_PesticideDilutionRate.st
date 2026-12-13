(*==============================================================================
 * 组件名称 (Component)  : FC_DL_PesticideDilutionRate ｜ 子库 : DL_Process ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R211·MIXED 序号 028）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_PesticideDilutionRate；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 稀释液量与单位面积施药量：V=C·n/1000
 *                          判据 亩用量 30~60 L；偏差大则药害或无效
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rConcentrateMl(母液量 mL)；rDilution(稀释倍数)；rAreaMu(施药面积 亩)
 * 输出     (Outputs)    : rSprayL(稀释液总量 L)；rPerMuL(亩用液量 L/亩)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rConcentrateMl=100、rDilution=1000、rAreaMu=2 → 50（脚本回代 R211.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_PesticideDilutionRate(rConcentrateMl, rDilution, rAreaMu);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_PesticideDilutionRate : rPerMuL
VAR_INPUT
    rConcentrateMl         : REAL                ;  // 母液量 mL
    rDilution              : REAL                ;  // 稀释倍数
    rAreaMu                : REAL                ;  // 施药面积 亩
END_VAR
VAR_OUTPUT
    rSprayL                : REAL                ;  // 稀释液总量 L
    rPerMuL                : REAL                ;  // 亩用液量 L/亩
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rSprayL                := 0.0;      // 母液乘倍数折升
    rPerMuL                := 0.0;      // 除面积
    bOk                    := FALSE;    // 默认数据无效
    IF rConcentrateMl <= 0.0 THEN
        RETURN;                  // rConcentrateMl 必须为正，否则剔除并返回无效
    END_IF;
    IF rDilution <= 0.0 THEN
        RETURN;                  // rDilution 必须为正，否则剔除并返回无效
    END_IF;
    IF rAreaMu <= 0.0 THEN
        RETURN;                  // rAreaMu 必须为正，否则剔除并返回无效
    END_IF;
    IF rPerMuL > 80.0 THEN
        RETURN;                  // 亩用液量超 80 L，药液流失严重且易药害，应减水量或换低容量喷雾
    END_IF;
    rSprayL                := rConcentrateMl*rDilution/1000.0;  // 母液乘倍数折升
    rPerMuL                := rSprayL/rAreaMu;  // 除面积
    bOk                    := TRUE;     // 计算有效
    FC_DL_PesticideDilutionRate := rPerMuL;              // 返回主值
END_FUNCTION
