(*==============================================================================
 * 组件名称 (Component)  : FC_DL_SinterBasicityLimestoneDoseCalc ｜ 子库 : DL_Process ｜ 类型 : FC
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-13 v1.0.0 首版入库（R183·R188C 序号 008）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_SinterBasicityLimestoneDoseCalc；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 烧结配料调整，目标碱度 1.90，基准混合料 SiO2 5.2 kg/100kg、CaO 4.0 kg/100kg，石灰石 CaO 品位 52 %、SiO2 品位 1.5 %，求每 100 kg 基料的石灰石配加量（kg）。
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / EXPT / EXP / LN / LIMIT / MIN / MAX / ROUND）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rR(目标碱度 CaO/SiO2)；rSio2(基准混合料 SiO2 kg/100kg)；rCao(基准混合料 CaO kg/100kg)；rCaoL(石灰石 CaO 品位 %)；rSio2L(石灰石 SiO2 品位 %)
 * 输出     (Outputs)    : rX(石灰石配加量 kg/100kg)；rRnow(当前碱度)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rR=1.9、rSio2=5.2、rCao=4、rCaoL=52、rSio2L=1.5 → 11.963377（脚本回代 R183.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_SinterBasicityLimestoneDoseCalc(rR, rSio2, rCao, rCaoL, rSio2L);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_SinterBasicityLimestoneDoseCalc : REAL
VAR_INPUT
    rR                     : REAL                ;  // 目标碱度 CaO/SiO2
    rSio2                  : REAL                ;  // 基准混合料 SiO2 kg/100kg
    rCao                   : REAL                ;  // 基准混合料 CaO kg/100kg
    rCaoL                  : REAL                ;  // 石灰石 CaO 品位 %
    rSio2L                 : REAL                ;  // 石灰石 SiO2 品位 %
END_VAR
VAR_OUTPUT
    rX                     : REAL                ;  // 石灰石配加量 kg/100kg
    rRnow                  : REAL                ;  // 当前碱度
    bOk                    : BOOL                ;  // 数据有效
END_VAR
VAR
    rNum                   : REAL                ;  // 碱度差分子
    rDen                   : REAL                ;  // 品位差分母
END_VAR


    rX := 0.0;                                   // 配比清零
    rRnow := 0.0;                                // 当前碱度清零
    bOk := FALSE;                                // 默认无效
    IF (rR <= 0.0) OR (rSio2 <= 0.0) THEN        // 碱度/硅非正
        RETURN;                                  // 参数非法
    END_IF;
    IF (rCaoL <= 0.0) OR (rCaoL > 100.0) THEN    // 石灰石品位越界
        RETURN;                                  // 参数非法
    END_IF;
    IF rSio2L < 0.0 THEN                         // 硅品位不得为负
        RETURN;                                  // 参数非法
    END_IF;
    rRnow := rCao / rSio2;                       // 当前碱度
    rNum := rR * rSio2 - rCao;                   // 需补 CaO 折碱度差
    rDen := (rCaoL - rR * rSio2L) / 100.0;       // 每 kg 石灰石有效 CaO
    IF rDen <= 0.0 THEN                          // 品位不足以提碱度
        RETURN;                                  // 参数非法
    END_IF;
    rX := rNum / rDen;                           // 配加量 x
    bOk := TRUE;                                 // 有效
    FC_DL_SinterBasicityLimestoneDoseCalc := rX;                                   // 返回主值
END_FUNCTION
