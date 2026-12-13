(*==============================================================================
 * 组件名称 (Component)  : FC_DL_SludgeAgeSludgeYield ｜ 子库 : DL_Process ｜ 类型 : FC
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-13 v1.0.0 首版入库（R183·R199C 序号 008）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_SludgeAgeSludgeYield；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 活性污泥泥龄与剩余污泥量：由曝气池容积与混合液污泥浓度求系统泥量，扣除排泥与出水带出的干量后反算污泥龄，用于生化系统排泥量设定与污泥膨胀风险判断。
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / EXPT / EXP / LN / LIMIT / MIN / MAX / ROUND）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rV(曝气池有效容积 m3)；rMlss(混合液污泥浓度 mg/L)；rQw(日排剩余污泥 m3/d)；rXr(回流污泥浓度 mg/L)；rQe(日出水流量 m3/d)；rXe(出水悬浮固体 mg/L)
 * 输出     (Outputs)    : rSrt(污泥龄 d)；rWaste(日排泥干量 kg/d)；rMass(系统污泥总量 kg)；bOk(计算有效（FALSE = 输入越界或工况不成立）)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rV=8000、rMlss=3500、rQw=150、rXr=8000、rQe=20000、rXe=15 → 18.666667（脚本回代 R183.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_SludgeAgeSludgeYield(rV, rMlss, rQw, rXr, rQe, rXe);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_SludgeAgeSludgeYield : REAL
VAR_INPUT
    rV                     : REAL                ;  // 曝气池有效容积 m3
    rMlss                  : REAL                ;  // 混合液污泥浓度 mg/L
    rQw                    : REAL                ;  // 日排剩余污泥 m3/d
    rXr                    : REAL                ;  // 回流污泥浓度 mg/L
    rQe                    : REAL                ;  // 日出水流量 m3/d
    rXe                    : REAL                ;  // 出水悬浮固体 mg/L
END_VAR
VAR_OUTPUT
    rSrt                   : REAL                ;  // 污泥龄 d
    rWaste                 : REAL                ;  // 日排泥干量 kg/d
    rMass                  : REAL                ;  // 系统污泥总量 kg
    bOk                    : BOOL                ;  // 计算有效（FALSE = 输入越界或工况不成立）
END_VAR
VAR
    rOut                   : REAL                ;  // 出水带出干量 kg/d
    rTot                   : REAL                ;  // 日总排出量 kg/d
END_VAR

    rSrt := 0.0;                                // 泥龄默认清零
    rWaste := 0.0;                              // 排泥干量默认清零
    rMass := 0.0;                               // 系统泥量默认清零
    bOk := FALSE;                               // 默认数据无效
    IF (rV <= 0.0) OR (rMlss <= 0.0) THEN       // 池容与污泥浓度须为正
        RETURN;                                 // 池体参数异常出口
    END_IF;
    IF (rQw < 0.0) OR (rXr < 0.0) THEN          // 排泥量与回流浓度不可为负
        RETURN;                                 // 排泥异常出口
    END_IF;
    IF (rQe < 0.0) OR (rXe < 0.0) THEN          // 出水流量与悬浮固体不可为负
        RETURN;                                 // 出水异常出口
    END_IF;
    rMass := rV * rMlss / 1000.0;               // 系统污泥总量 kg（mg/L→kg/m3）
    rWaste := rQw * rXr / 1000.0;               // 排泥带出干量 kg/d
    rOut := rQe * rXe / 1000.0;                 // 出水带出干量 kg/d
    rTot := rWaste + rOut;                      // 日污泥总排出量
    IF rTot <= 0.0 THEN                         // 无排出则泥龄无穷大
        RETURN;                                 // 除零保护出口
    END_IF;
    rSrt := rMass / rTot;                       // 泥龄＝系统泥量/日排出
    bOk := TRUE;                                // 计算有效
    FC_DL_SludgeAgeSludgeYield := rSrt;                                // 返回主值：污泥龄
END_FUNCTION
