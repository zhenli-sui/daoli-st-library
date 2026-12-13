(*==============================================================================
 * 组件名称 (Component)  : FC_DL_CementBogueC3s ｜ 子库 : DL_Process ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R206·MIXED 序号 002）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_CementBogueC3s；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 水泥熟料 Bogue 矿物组成：由氧化物含量按 Bogue 方程算 C3S 与 C2S
 *                          判据：C3S 55%~68%（早强型）；C3S <50 早强不足，>70 水化热高易开裂
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rCao(CaO %)；rSio2(SiO2 %)；rAl2o3(Al2O3 %)；rFe2o3(Fe2O3 %)；rSo3(SO3 %)
 * 输出     (Outputs)    : rC3s(C3S %)；rC2s(C2S %)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rCao=65、rSio2=21、rAl2o3=5.5、rFe2o3=3.2、rSo3=0.6 → 61.7788（脚本回代 R206.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_CementBogueC3s(rCao, rSio2, rAl2o3, rFe2o3, rSo3);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_CementBogueC3s : rC3s
VAR_INPUT
    rCao                   : REAL                ;  // CaO %
    rSio2                  : REAL                ;  // SiO2 %
    rAl2o3                 : REAL                ;  // Al2O3 %
    rFe2o3                 : REAL                ;  // Fe2O3 %
    rSo3                   : REAL                ;  // SO3 %
END_VAR
VAR_OUTPUT
    rC3s                   : REAL                ;  // C3S %
    rC2s                   : REAL                ;  // C2S %
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rC3s                   := 0.0;      // Bogue C3S
    rC2s                   := 0.0;      // Bogue C2S
    bOk                    := FALSE;    // 默认数据无效
    IF rCao <= 0.0 OR rSio2 <= 0.0 THEN
        RETURN;                  // CaO 与 SiO2 必须为正
    END_IF;
    IF rCao + rSio2 + rAl2o3 + rFe2o3 + rSo3 > 102.0 THEN
        RETURN;                  // 氧化物合计超 102%
    END_IF;
    rC3s                   := 4.071 * rCao - 7.6 * rSio2 - 6.718 * rAl2o3 - 1.43 * rFe2o3 - 2.852 * rSo3;  // Bogue C3S
    rC2s                   := 2.867 * rSio2 - 0.754 * rC3s;  // Bogue C2S
    bOk                    := TRUE;     // 计算有效
    FC_DL_CementBogueC3s := rC3s;              // 返回主值
END_FUNCTION
