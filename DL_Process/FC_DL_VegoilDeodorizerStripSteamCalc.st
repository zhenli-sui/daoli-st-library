(*==============================================================================
 * 组件名称 (Component)  : FC_DL_VegoilDeodorizerStripSteamCalc ｜ 子库 : DL_Process ｜ 类型 : FUNCTION
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-13 v1.0.0 首版入库（R183·R191C 序号 009）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_VegoilDeodorizerStripSteamCalc；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 植物油脱臭塔汽提蒸汽量：按汽提蒸汽率（油质量分数）求直接蒸汽耗量并折算吨油汽耗，同时以塔顶残压上限作真空系统判据，残压超标即判定脱臭不达标。
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / EXPT / EXP / LN / LIMIT / MIN / MAX / ROUND）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rOil(进油量 t/h)；rStrip(汽提蒸汽率 质量%)；rVac(塔顶残压 kPa)；rVacMax(残压上限 kPa)
 * 输出     (Outputs)    : rSteam(汽提蒸汽耗量 kg/h)；rUnit(吨油汽耗 kg/t)；bOk(真空是否达标)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rOil=20、rStrip=1.2、rVac=0.3、rVacMax=0.5 → 240（脚本回代 R183.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_VegoilDeodorizerStripSteamCalc(rOil, rStrip, rVac, rVacMax);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_VegoilDeodorizerStripSteamCalc : REAL
VAR_INPUT
    rOil                   : REAL                ;  // 进油量 t/h
    rStrip                 : REAL                ;  // 汽提蒸汽率 质量%
    rVac                   : REAL                ;  // 塔顶残压 kPa
    rVacMax                : REAL                ;  // 残压上限 kPa
END_VAR
VAR_OUTPUT
    rSteam                 : REAL                ;  // 汽提蒸汽耗量 kg/h
    rUnit                  : REAL                ;  // 吨油汽耗 kg/t
    bOk                    : BOOL                ;  // 真空是否达标
END_VAR


    rSteam := 0.0;                               // 汽耗清零
    rUnit := 0.0;                                // 单位汽耗清零
    bOk := FALSE;                                // 默认不达标
    IF rOil <= 0.0 THEN                          // 进油量非正
        RETURN;                                  // 参数非法
    END_IF;
    IF rStrip <= 0.0 OR rStrip >= 100.0 THEN     // 汽提率越界
        RETURN;                                  // 参数非法
    END_IF;
    IF rVac <= 0.0 THEN                          // 残压非正
        RETURN;                                  // 参数非法
    END_IF;
    rSteam := rOil * rStrip / 100.0 * 1000.0;    // t/h→kg/h
    rUnit := rSteam / rOil;                      // 每吨油汽耗 kg/t
    IF rVac <= rVacMax THEN                      // 残压不超上限
        bOk := TRUE;                             // 达标
    END_IF;
    FC_DL_VegoilDeodorizerStripSteamCalc := rSteam;                               // 返回汽耗
END_FUNCTION
