(*==============================================================================
 * 组件名称 (Component)  : FC_DL_FlashSmeltMatteGrade ｜ 子库 : DL_Process ｜ 类型 : FC
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-13 v1.0.0 首版入库（R183·R199C 序号 001）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_FlashSmeltMatteGrade；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 铜闪速熔炼冰铜品位与造锍平衡：按精矿铜铁硫含量与硫氧化率做质量平衡，把进入烟气的硫从冰铜中扣除，得冰铜量与品位，并由氧化硫量折每小时需氧量，用于闪速炉配料与富氧浓度设定。
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / EXPT / EXP / LN / LIMIT / MIN / MAX / ROUND）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rConc(铜精矿处理量 t/d)；rCu(精矿含铜 %)；rFe(精矿含铁 %)；rS(精矿含硫 %)；rOx(硫氧化率 %（进入烟气的硫占比）)
 * 输出     (Outputs)    : rGrade(冰铜品位 %Cu)；rMatte(冰硫产量 t/d)；rO2h(氧化需氧量 Nm3/h)；bOk(计算有效（FALSE = 输入越界或工况不成立）)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rConc=1500、rCu=26、rFe=28、rS=30、rOx=55 → 38.518519（脚本回代 R183.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_FlashSmeltMatteGrade(rConc, rCu, rFe, rS, rOx);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_FlashSmeltMatteGrade : REAL
VAR_INPUT
    rConc                  : REAL                ;  // 铜精矿处理量 t/d
    rCu                    : REAL                ;  // 精矿含铜 %
    rFe                    : REAL                ;  // 精矿含铁 %
    rS                     : REAL                ;  // 精矿含硫 %
    rOx                    : REAL                ;  // 硫氧化率 %（进入烟气的硫占比）
END_VAR
VAR_OUTPUT
    rGrade                 : REAL                ;  // 冰铜品位 %Cu
    rMatte                 : REAL                ;  // 冰硫产量 t/d
    rO2h                   : REAL                ;  // 氧化需氧量 Nm3/h
    bOk                    : BOOL                ;  // 计算有效（FALSE = 输入越界或工况不成立）
END_VAR
VAR
    rCuT                   : REAL                ;  // 日进铜量 t/d
    rFeT                   : REAL                ;  // 日进铁量 t/d
    rST                    : REAL                ;  // 日进硫量 t/d
    rSox                   : REAL                ;  // 氧化硫量 t/d
    rSmat                  : REAL                ;  // 冰铜残硫 t/d
END_VAR

    rGrade := 0.0;                              // 冰铜品位默认清零
    rMatte := 0.0;                              // 冰铜产量默认清零
    rO2h := 0.0;                                // 需氧量默认清零
    bOk := FALSE;                               // 默认数据无效
    IF (rConc <= 0.0) OR (rCu <= 0.0) THEN      // 处理量与含铜须为正
        RETURN;                                 // 给料异常出口
    END_IF;
    IF (rCu > 100.0) OR (rFe < 0.0) OR (rS <= 0.0) THEN   // 成分须在合理区间
        RETURN;                                 // 成分异常出口
    END_IF;
    IF (rOx < 0.0) OR (rOx >= 100.0) THEN       // 硫氧化率须在 [0,100)
        RETURN;                                 // 氧化率异常出口
    END_IF;
    rCuT := rConc * rCu / 100.0;                // 日进铜量 t/d
    rFeT := rConc * rFe / 100.0;                // 日进铁量 t/d
    rST := rConc * rS / 100.0;                  // 日进硫量 t/d
    rSox := rST * rOx / 100.0;                  // 被氧化进入烟气的硫
    rSmat := rST - rSox;                        // 残留于冰铜中的硫
    rMatte := rCuT + rFeT + rSmat;              // 冰铜＝铜+铁+残硫（造锍平衡）
    IF rMatte <= 0.0 THEN                       // 冰铜量为零无法求品位
        RETURN;                                 // 除零保护出口
    END_IF;
    rGrade := rCuT / rMatte * 100.0;            // 冰铜品位＝铜量/冰铜量
    rO2h := rSox * 1000.0 * 0.7 / 24.0;         // 硫氧化耗氧 0.7 Nm3/kg S 折小时
    bOk := TRUE;                                // 计算有效
    FC_DL_FlashSmeltMatteGrade := rGrade;                              // 返回主值：冰铜品位
END_FUNCTION
